// voice-parse: what a trader said → invoice lines, using Claude.
//
// The app turns speech into text in the browser, then sends the text and
// the trader's saved products here. Claude picks out only the things that
// were sold (ignoring chit-chat), with quantities, units and prices, and
// matches them to saved products. The app keeps its on-device parser as
// the fallback when this is unreachable.
//
// Auth: Supabase verifies the caller's JWT before this runs (the default
// for functions), so only signed-in users can spend the API key.
// Secret: ANTHROPIC_API_KEY (Dashboard → Edge Functions → Secrets).

import Anthropic from "npm:@anthropic-ai/sdk@0.133.0";
import { zodOutputFormat } from "npm:@anthropic-ai/sdk@0.133.0/helpers/zod";
import { z } from "npm:zod@4.6.5";

export interface CatalogProduct {
  id: string;
  name: string;
  unit_price_kobo: number;
  unit?: string | null;
}

export interface VoiceParseRequest {
  transcript: string;
  products: CatalogProduct[];
}

/** Mirrors ParsedItem in lib/features/voice/domain/voice_parse_result.dart. */
export interface ParsedItem {
  name: string;
  quantity: number;
  unit?: string;
  /** Omitted when no price was spoken and no saved product matched. */
  unit_price_kobo?: number;
  product_id?: string;
  /** 0–1. */
  confidence: number;
}

export interface VoiceParseResponse {
  transcript: string;
  detected_language?: "en" | "pcm";
  items: ParsedItem[];
  warnings: string[];
}

const MODEL = "claude-haiku-5-5";
const MAX_TRANSCRIPT = 4000;
const MAX_PRODUCTS = 500;

// What Claude returns. Prices are in naira (as spoken); the function
// converts to kobo and checks product ids against the catalog.
const Extraction = z.object({
  language: z.enum(["en", "pcm"]),
  items: z.array(
    z.object({
      name: z.string(),
      quantity: z.number(),
      unit: z.string().nullable(),
      product_id: z.string().nullable(),
      unit_price_naira: z.number().nullable(),
      price_was_spoken: z.boolean(),
      confidence: z.number(),
    }),
  ),
});

const SYSTEM = `You read what a Nigerian market trader said while making an invoice, in English or Nigerian Pidgin, and list only the goods that were sold.

Rules:
- Ignore everything that is not an item being sold: greetings, filler ("okay", "so", "abeg", "let me see", "that's all", "thank you"), customer names, and talk about payment or delivery.
- A speech-to-text engine wrote the words, so expect mishearings ("to bags" = 2 bags, "for tins" = 4 tins, "indomi" = Indomie). Read numbers in words or digits; "k" means thousand ("40k" = 40,000); "half" = 0.5; "one one" (Pidgin) means "each".
- Unit price vs total: a price with "each", "per", "one one" or "a piece" is the unit price. A price after "for" or "na" with a quantity above 1 is usually the total for that line, so divide it by the quantity. Use the trader's saved price to decide when it's unclear (whichever reading is closer to the saved unit price), and lower the confidence.
- Match each item to a saved product when it is clearly the same thing; use that product's id and its exact name. Otherwise product_id is null and name is the item as said, in Title Case.
- unit_price_naira: the spoken unit price; if none was spoken, the saved product's price; otherwise null. price_was_spoken says which.
- unit: the unit said (bag, carton, tin, crate, kg, mudu, paint…), singular; if none, the saved product's unit; otherwise null.
- quantity defaults to 1 when none is said.
- confidence (0–1): how sure you are about this line. Below 0.8 when you guessed the product, the quantity or whether a price was the total.
- language: "pcm" if the trader spoke Pidgin, otherwise "en".
- If nothing was sold, return an empty items list.`;

const anthropic = new Anthropic(); // ANTHROPIC_API_KEY from the environment

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

function readRequest(body: unknown): VoiceParseRequest | null {
  if (typeof body !== "object" || body === null) return null;
  const { transcript, products } = body as Record<string, unknown>;
  if (typeof transcript !== "string" || !Array.isArray(products)) return null;
  const catalog = products
    .filter(
      (p): p is CatalogProduct =>
        typeof p?.id === "string" &&
        typeof p?.name === "string" &&
        typeof p?.unit_price_kobo === "number",
    )
    .slice(0, MAX_PRODUCTS);
  return { transcript: transcript.slice(0, MAX_TRANSCRIPT), products: catalog };
}

/** Turns Claude's lines into the app's contract, trusting only known ids. */
function finish(
  req: VoiceParseRequest,
  extraction: z.infer<typeof Extraction>,
): VoiceParseResponse {
  const byId = new Map(req.products.map((p) => [p.id, p]));
  const warnings: string[] = [];
  const items: ParsedItem[] = [];
  for (const line of extraction.items) {
    if (!line.name.trim() || !(line.quantity > 0)) continue;
    const product = line.product_id ? byId.get(line.product_id) : undefined;
    const naira = line.unit_price_naira;
    const unitPriceKobo = naira != null && naira > 0
      ? Math.round(naira * 100)
      : product?.unit_price_kobo;
    if (unitPriceKobo == null) warnings.push(`missing_price:${line.name}`);
    items.push({
      name: product?.name ?? line.name.trim(),
      quantity: line.quantity,
      unit: line.unit ?? product?.unit ?? undefined,
      unit_price_kobo: unitPriceKobo,
      product_id: product?.id,
      confidence: Math.min(1, Math.max(0, line.confidence)),
    });
  }
  return {
    transcript: req.transcript,
    detected_language: extraction.language,
    items,
    warnings,
  };
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (request.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const req = readRequest(await request.json().catch(() => null));
  if (!req) return json({ error: "bad_request" }, 400);
  if (!req.transcript.trim()) {
    return json({ transcript: "", items: [], warnings: [] });
  }

  const catalog = req.products.map((p) => ({
    id: p.id,
    name: p.name,
    unit: p.unit ?? null,
    unit_price_naira: p.unit_price_kobo / 100,
  }));

  try {
    const response = await anthropic.messages.parse({
      model: MODEL,
      max_tokens: 4000,
      // A short extraction: keep thinking light so the list comes back fast.
      output_config: { effort: "low", format: zodOutputFormat(Extraction) },
      system: SYSTEM,
      messages: [
        {
          role: "user",
          content: `Saved products (JSON):\n${JSON.stringify(catalog)}\n\n` +
            `What the trader said:\n<speech>${req.transcript}</speech>`,
        },
      ],
    });

    if (response.stop_reason === "refusal" || !response.parsed_output) {
      return json({ error: "no_result", stop_reason: response.stop_reason }, 502);
    }
    return json(finish(req, response.parsed_output));
  } catch (error) {
    if (error instanceof Anthropic.RateLimitError) {
      return json({ error: "rate_limited" }, 429);
    }
    if (error instanceof Anthropic.AuthenticationError) {
      console.error("ANTHROPIC_API_KEY is missing or invalid");
      return json({ error: "not_configured" }, 503);
    }
    if (error instanceof Anthropic.APIError) {
      console.error(`Claude API error ${error.status}: ${error.message}`);
      return json({ error: "upstream_error" }, 502);
    }
    console.error(error);
    return json({ error: "internal_error" }, 500);
  }
});
