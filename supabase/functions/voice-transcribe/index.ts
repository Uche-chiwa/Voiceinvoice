// voice-transcribe: a recording of what the trader said → the words and the
// invoice lines, using Groq (free tier).
//
//  1. Whisper (whisper-large-v3) writes down the audio. Its prompt carries
//     the trader's product names, so "Indomie" isn't heard as "in the me".
//  2. An open model (openai/gpt-oss-120b, strict JSON schema) picks out only
//     the goods sold, with quantities, units and prices, matched to the
//     saved products.
//
// The app shows the words (editable) and the items. If step 2 fails, the
// words still come back and the app reads the items itself.
//
// Auth: Supabase checks the caller's token before this runs, and the function
// then confirms it belongs to a signed-in user (see isSignedIn), so only app
// users can spend the key.
// Secret: GROQ_API_KEY (Dashboard → Edge Functions → Secrets).

const GROQ = "https://api.groq.com/openai/v1";
const WHISPER = "whisper-large-v3";
const PICKER = "openai/gpt-oss-120b";
const MAX_AUDIO_BYTES = 20 * 1024 * 1024; // Groq's free tier allows 25 MB.
const MAX_PRODUCTS = 300;

export interface CatalogProduct {
  id: string;
  name: string;
  unit_price_kobo: number;
  unit?: string | null;
}

export interface VoiceTranscribeRequest {
  /** Base64 of the recording (webm from Chrome, mp4 from iPhone Safari). */
  audio_base64: string;
  mime_type: string;
  products: CatalogProduct[];
}

/** Mirrors ParsedItem in lib/features/voice/domain/voice_parse_result.dart. */
export interface ParsedItem {
  name: string;
  quantity: number;
  unit?: string;
  unit_price_kobo?: number;
  product_id?: string;
  confidence: number;
}

export interface VoiceTranscribeResponse {
  transcript: string;
  /** Null when the words came back but the items couldn't be picked. */
  items: ParsedItem[] | null;
  warnings: string[];
}

const PICKER_SYSTEM = `You read what a Nigerian market trader said while making an invoice (English or Nigerian Pidgin) and list only the goods that were sold.

Rules:
- Ignore everything that is not an item being sold: greetings, filler, customer names, and talk about payment or delivery ("she paid 20k", "will pay on Friday").
- The words came from speech-to-text, so expect mishearings ("bucks" = bags, "R10,000" = ₦10,000, "to bags" = 2 bags, "for tins" = 4 tins). Read numbers in words or digits; "k" means thousand ("40k" = 40,000); "half" = 0.5; "one one" (Pidgin) means "each".
- Unit price vs total: a price with "each", "per", "one one" or "a piece" is the unit price. A price after "for" or "na" with a quantity above 1 is usually the total for that line, so divide it by the quantity. Use the saved price to decide when unclear (whichever reading is closer to the saved unit price), and lower the confidence.
- Match each item to a saved product when it is clearly the same thing; use that product's id and exact name. Otherwise product_id is null and name is the item as said, in Title Case.
- unit_price_naira: the spoken unit price; if none, the saved product's price; otherwise null.
- unit: the unit said (bag, carton, tin, crate, kg, mudu, paint…), singular; if none, the saved product's unit; otherwise null.
- quantity defaults to 1 when none is said.
- confidence (0–1): below 0.8 when you guessed the product, the quantity or whether a price was the total.
- If nothing was sold, return an empty items list.`;

const PICKER_SCHEMA = {
  type: "object",
  additionalProperties: false,
  required: ["items"],
  properties: {
    items: {
      type: "array",
      items: {
        type: "object",
        additionalProperties: false,
        required: [
          "name",
          "quantity",
          "unit",
          "product_id",
          "unit_price_naira",
          "confidence",
        ],
        properties: {
          name: { type: "string" },
          quantity: { type: "number" },
          unit: { type: ["string", "null"] },
          product_id: { type: ["string", "null"] },
          unit_price_naira: { type: ["number", "null"] },
          confidence: { type: "number" },
        },
      },
    },
  },
};

interface PickedLine {
  name: string;
  quantity: number;
  unit: string | null;
  product_id: string | null;
  unit_price_naira: number | null;
  confidence: number;
}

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

function readRequest(body: unknown): VoiceTranscribeRequest | null {
  if (typeof body !== "object" || body === null) return null;
  const { audio_base64, mime_type, products } = body as Record<string, unknown>;
  if (typeof audio_base64 !== "string" || typeof mime_type !== "string") {
    return null;
  }
  const catalog = (Array.isArray(products) ? products : [])
    .filter(
      (p): p is CatalogProduct =>
        typeof p?.id === "string" &&
        typeof p?.name === "string" &&
        typeof p?.unit_price_kobo === "number",
    )
    .slice(0, MAX_PRODUCTS);
  return { audio_base64, mime_type, products: catalog };
}

function decodeBase64(data: string): Uint8Array {
  const binary = atob(data);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

/** "audio/mp4;codecs=mp4a" → "recording.mp4", so Groq knows the format. */
function fileName(mime: string): string {
  const type = mime.split(";")[0].trim().toLowerCase();
  const ext = ({
    "audio/webm": "webm",
    "audio/mp4": "mp4",
    "audio/x-m4a": "m4a",
    "audio/m4a": "m4a",
    "audio/ogg": "ogg",
    "audio/wav": "wav",
    "audio/mpeg": "mp3",
  } as Record<string, string>)[type] ?? "webm";
  return `recording.${ext}`;
}

/** Whisper's prompt (≤224 tokens): the setting and the product names. */
function whisperPrompt(products: CatalogProduct[]): string {
  let prompt =
    "A Nigerian market trader lists what a customer bought, with prices in naira, e.g. two bags of rice for 40k, three tins of milk, 500 each.";
  const names = products.map((p) => p.name);
  if (names.length > 0) prompt += ` Products: ${names.join(", ")}.`;
  return prompt.slice(0, 700); // ~200 tokens.
}

async function transcribe(
  key: string,
  audio: Uint8Array,
  mime: string,
  products: CatalogProduct[],
): Promise<string> {
  const form = new FormData();
  form.append("model", WHISPER);
  form.append(
    "file",
    new Blob([audio], { type: mime.split(";")[0] }),
    fileName(mime),
  );
  form.append("language", "en");
  form.append("prompt", whisperPrompt(products));
  form.append("response_format", "json");
  const res = await fetch(`${GROQ}/audio/transcriptions`, {
    method: "POST",
    headers: { Authorization: `Bearer ${key}` },
    body: form,
  });
  if (!res.ok) {
    throw new GroqError(res.status, await res.text());
  }
  const data = await res.json() as { text?: string };
  return (data.text ?? "").trim();
}

async function pickItems(
  key: string,
  transcript: string,
  products: CatalogProduct[],
): Promise<PickedLine[]> {
  const catalog = products.map((p) => ({
    id: p.id,
    name: p.name,
    unit: p.unit ?? null,
    unit_price_naira: p.unit_price_kobo / 100,
  }));
  const res = await fetch(`${GROQ}/chat/completions`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${key}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      model: PICKER,
      temperature: 0,
      response_format: {
        type: "json_schema",
        json_schema: { name: "invoice_items", strict: true, schema: PICKER_SCHEMA },
      },
      messages: [
        { role: "system", content: PICKER_SYSTEM },
        {
          role: "user",
          content: `Saved products (JSON):\n${JSON.stringify(catalog)}\n\n` +
            `What the trader said:\n<speech>${transcript}</speech>`,
        },
      ],
    }),
  });
  if (!res.ok) throw new GroqError(res.status, await res.text());
  const data = await res.json() as {
    choices?: { message?: { content?: string } }[];
  };
  const content = data.choices?.[0]?.message?.content ?? "";
  const parsed = JSON.parse(content) as { items?: PickedLine[] };
  return Array.isArray(parsed.items) ? parsed.items : [];
}

/** Picked lines → the app's contract, trusting only known product ids. */
function toItems(lines: PickedLine[], products: CatalogProduct[]) {
  const byId = new Map(products.map((p) => [p.id, p]));
  const warnings: string[] = [];
  const items: ParsedItem[] = [];
  for (const line of lines) {
    if (typeof line.name !== "string" || !line.name.trim()) continue;
    if (!(typeof line.quantity === "number" && line.quantity > 0)) continue;
    const product = line.product_id ? byId.get(line.product_id) : undefined;
    const naira = line.unit_price_naira;
    const unitPriceKobo = typeof naira === "number" && naira > 0
      ? Math.round(naira * 100)
      : product?.unit_price_kobo;
    if (unitPriceKobo == null) warnings.push(`missing_price:${line.name}`);
    items.push({
      name: product?.name ?? line.name.trim(),
      quantity: line.quantity,
      unit: line.unit ?? product?.unit ?? undefined,
      unit_price_kobo: unitPriceKobo,
      product_id: product?.id,
      confidence: Math.min(1, Math.max(0, Number(line.confidence) || 0)),
    });
  }
  return { items, warnings };
}

class GroqError extends Error {
  constructor(readonly status: number, detail: string) {
    super(`Groq ${status}: ${detail.slice(0, 300)}`);
  }
}

/**
 * True when the caller is a signed-in user. The gateway's JWT check also lets
 * through the app's public (publishable) key, which anyone can read from the
 * app, so this asks Supabase Auth who the token belongs to.
 */
async function isSignedIn(request: Request): Promise<boolean> {
  const auth = request.headers.get("Authorization") ?? "";
  const url = Deno.env.get("SUPABASE_URL");
  // The app sends its publishable key as `apikey`; fall back to the anon key.
  const anonKey = request.headers.get("apikey") ??
    Deno.env.get("SUPABASE_ANON_KEY");
  if (!auth.startsWith("Bearer ") || !url || !anonKey) return false;
  const res = await fetch(`${url}/auth/v1/user`, {
    headers: { Authorization: auth, apikey: anonKey },
  }).catch(() => null);
  if (!res?.ok) return false;
  const user = await res.json().catch(() => null) as { id?: string } | null;
  return typeof user?.id === "string";
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (request.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  if (!(await isSignedIn(request))) return json({ error: "unauthorized" }, 401);

  const key = Deno.env.get("GROQ_API_KEY");
  if (!key) {
    console.error("GROQ_API_KEY is not set");
    return json({ error: "not_configured" }, 503);
  }

  const req = readRequest(await request.json().catch(() => null));
  if (!req) return json({ error: "bad_request" }, 400);

  let audio: Uint8Array;
  try {
    audio = decodeBase64(req.audio_base64);
  } catch {
    return json({ error: "bad_audio" }, 400);
  }
  if (audio.length === 0) return json({ error: "empty_audio" }, 400);
  if (audio.length > MAX_AUDIO_BYTES) return json({ error: "too_long" }, 413);

  let transcript: string;
  try {
    transcript = await transcribe(key, audio, req.mime_type, req.products);
  } catch (error) {
    console.error(error);
    const status = error instanceof GroqError && error.status === 429 ? 429 : 502;
    return json({ error: status === 429 ? "rate_limited" : "transcribe_failed" }, status);
  }
  if (!transcript) {
    const empty: VoiceTranscribeResponse = { transcript: "", items: [], warnings: [] };
    return json(empty);
  }

  // The words are the main thing; if picking fails, the app reads them.
  try {
    const lines = await pickItems(key, transcript, req.products);
    const { items, warnings } = toItems(lines, req.products);
    const result: VoiceTranscribeResponse = { transcript, items, warnings };
    return json(result);
  } catch (error) {
    console.error(error);
    const result: VoiceTranscribeResponse = {
      transcript,
      items: null,
      warnings: ["items_unavailable"],
    };
    return json(result);
  }
});
