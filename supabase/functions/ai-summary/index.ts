// ai-summary: the day's figures → a short, friendly summary for the trader,
// in English or Nigerian Pidgin, using Claude.
//
// The app works out every figure on the device (so the numbers are right
// offline and can't be made up); this function only rewords them, adding
// at most two practical tips. The app keeps the result until the figures
// change, and falls back to its own sentences when this is unreachable.
//
// Auth: Supabase verifies the caller's JWT before this runs, so only
// signed-in users can spend the API key.
// Secret: ANTHROPIC_API_KEY (Dashboard → Edge Functions → Secrets).

import Anthropic from "npm:@anthropic-ai/sdk@0.133.0";
import { zodOutputFormat } from "npm:@anthropic-ai/sdk@0.133.0/helpers/zod";
import { z } from "npm:zod@4.6.5";

/** Mirrors DailyFacts.toJson() in lib/features/summary/domain/daily_facts.dart. */
export interface DailyFacts {
  sales_today_naira: number;
  invoices_today: number;
  sales_yesterday_naira: number;
  payments_received_today_naira: number;
  owed_now_naira: number;
  owed_at_start_of_today_naira: number;
  top_debtors: { name: string; balance_naira: number; days_unpaid: number }[];
  best_sellers_this_week: {
    name: string;
    quantity: number;
    unit: string | null;
    revenue_naira: number;
  }[];
  low_stock: { name: string; left: number; unit: string | null }[];
}

export interface AiSummaryRequest {
  language: "en" | "pcm";
  facts: DailyFacts;
  /** The day the figures are for, e.g. "30 Oct 2026". */
  date?: string;
  /** False for an evening summary read later (don't say "today"). */
  is_today?: boolean;
}

export interface AiSummaryResponse {
  summary: string;
  tips: string[];
}

const MODEL = "claude-haiku-5-5";

const Summary = z.object({
  summary: z.string(),
  tips: z.array(z.string()),
});

const SYSTEM = `You write a short end-of-day style summary for a Nigerian market trader, from figures their invoicing app worked out. Many traders read slowly, and some will hear it read aloud by a phone voice.

Write:
- summary: 2 to 4 short sentences, warm and plain, like a helpful friend at the market. Cover today's sales (and how they compare with yesterday), money that came in, who owes the most and for how long, and the best seller, but only the parts that matter today. Skip anything that is zero or empty.
- tips: 0 to 2 short, practical next steps that follow from the figures, e.g. remind the top debtor if they have owed for a few days, restock an item that is running low, keep the best seller in stock. No generic business advice. An empty list is fine.

Rules:
- Use only the figures given. Never invent numbers, names, products or reasons.
- The figures are for one day. If is_today is true, say "today" and "yesterday". If it is false, the trader may read this the next day: name the date instead of "today" (e.g. "On 30 Oct you sold…") and say "the day before" instead of "yesterday". The fields named *_today and *_yesterday mean that day and the day before it.
- Money as naira with the ₦ sign and commas, no kobo unless it is not a whole number (₦40,000; ₦1,250.50).
- Simple words, short sentences, no jargon, no emoji, no headings or bullet characters.
- language "en": plain Nigerian English. language "pcm": natural Nigerian Pidgin (e.g. "You don sell ₦40,000 today", "Ada still dey owe you ₦15,000 for 5 days").`;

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

function readRequest(body: unknown): AiSummaryRequest | null {
  if (typeof body !== "object" || body === null) return null;
  const { language, facts, date, is_today } = body as Record<string, unknown>;
  if (language !== "en" && language !== "pcm") return null;
  if (typeof facts !== "object" || facts === null) return null;
  const f = facts as Record<string, unknown>;
  if (typeof f.sales_today_naira !== "number") return null;
  return {
    language,
    facts: facts as DailyFacts,
    date: typeof date === "string" ? date.slice(0, 40) : undefined,
    is_today: is_today !== false,
  };
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (request.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const req = readRequest(await request.json().catch(() => null));
  if (!req) return json({ error: "bad_request" }, 400);

  // Keep the request small: at most three of each list.
  const facts: DailyFacts = {
    ...req.facts,
    top_debtors: (req.facts.top_debtors ?? []).slice(0, 3),
    best_sellers_this_week: (req.facts.best_sellers_this_week ?? []).slice(0, 3),
    low_stock: (req.facts.low_stock ?? []).slice(0, 3),
  };

  try {
    const response = await anthropic.messages.parse({
      model: MODEL,
      max_tokens: 2000,
      output_config: { effort: "low", format: zodOutputFormat(Summary) },
      system: SYSTEM,
      messages: [
        {
          role: "user",
          content: `language: ${req.language}\n` +
            `date: ${req.date ?? "today"}\nis_today: ${req.is_today}\n\n` +
            `Figures (JSON):\n${JSON.stringify(facts)}`,
        },
      ],
    });

    const out = response.parsed_output;
    if (response.stop_reason === "refusal" || !out || !out.summary.trim()) {
      return json({ error: "no_result", stop_reason: response.stop_reason }, 502);
    }
    const result: AiSummaryResponse = {
      summary: out.summary.trim(),
      tips: out.tips.map((t) => t.trim()).filter(Boolean).slice(0, 2),
    };
    return json(result);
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
