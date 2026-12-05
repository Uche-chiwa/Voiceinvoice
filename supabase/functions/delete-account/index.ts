// delete-account: deletes the signed-in user's account and everything saved
// online for it.
//
//  1. Confirms who is calling (Supabase Auth, with the caller's own token).
//  2. Removes their files from the business-files bucket (storefront photos,
//     certificates), which a database cascade can't reach.
//  3. Deletes the auth user. Their businesses go with it (owner_id ... on
//     delete cascade), and with those every customer, product, invoice,
//     line, payment and activity entry.
//
// Uses the project's own admin key, which Supabase gives every function; it
// never leaves the server.

const BUCKET = "business-files";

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

/**
 * The admin key: a new-style secret key (`sb_secret_…`) when the project has
 * one, else the legacy service-role key.
 */
function adminKey(): string | null {
  const keys = Deno.env.get("SUPABASE_SECRET_KEYS");
  if (keys) {
    try {
      const parsed = JSON.parse(keys) as unknown;
      const values = Array.isArray(parsed)
        ? parsed
        : Object.values(parsed as Record<string, unknown>);
      const key = values.find((v) => typeof v === "string");
      if (typeof key === "string") return key;
    } catch {
      // Fall through to the legacy key.
    }
  }
  return Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? null;
}

/** New secret keys go only in `apikey`; legacy JWT keys in both headers. */
function adminHeaders(key: string): Record<string, string> {
  return key.startsWith("sb_")
    ? { apikey: key }
    : { apikey: key, Authorization: `Bearer ${key}` };
}

/** The caller's user id, or null if the token isn't a signed-in user's. */
async function callerId(request: Request, url: string): Promise<string | null> {
  const auth = request.headers.get("Authorization") ?? "";
  const apikey = request.headers.get("apikey") ??
    Deno.env.get("SUPABASE_ANON_KEY");
  if (!auth.startsWith("Bearer ") || !apikey) return null;
  const res = await fetch(`${url}/auth/v1/user`, {
    headers: { Authorization: auth, apikey },
  }).catch(() => null);
  if (!res?.ok) return null;
  const user = await res.json().catch(() => null) as { id?: string } | null;
  return typeof user?.id === "string" ? user.id : null;
}

async function removeFiles(
  url: string,
  headers: Record<string, string>,
  userId: string,
): Promise<void> {
  const res = await fetch(
    `${url}/rest/v1/businesses?owner_id=eq.${userId}&select=id`,
    { headers },
  );
  if (!res.ok) throw new Error(`businesses ${res.status}: ${await res.text()}`);
  const businesses = await res.json() as { id: string }[];
  for (const { id } of businesses) {
    // Files are stored as "<business_id>/<file_id>".
    for (let round = 0; round < 50; round++) {
      const list = await fetch(`${url}/storage/v1/object/list/${BUCKET}`, {
        method: "POST",
        headers: { ...headers, "Content-Type": "application/json" },
        body: JSON.stringify({ prefix: `${id}/`, limit: 100 }),
      });
      if (!list.ok) throw new Error(`list ${list.status}: ${await list.text()}`);
      const files = (await list.json() as { name: string; id: string | null }[])
        .filter((f) => f.id !== null); // null id = a folder
      if (files.length === 0) break;
      const del = await fetch(`${url}/storage/v1/object/${BUCKET}`, {
        method: "DELETE",
        headers: { ...headers, "Content-Type": "application/json" },
        body: JSON.stringify({ prefixes: files.map((f) => `${id}/${f.name}`) }),
      });
      if (!del.ok) throw new Error(`remove ${del.status}: ${await del.text()}`);
    }
  }
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (request.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const url = Deno.env.get("SUPABASE_URL");
  const key = adminKey();
  if (!url || !key) {
    console.error("SUPABASE_URL or the admin key is missing");
    return json({ error: "not_configured" }, 503);
  }

  const userId = await callerId(request, url);
  if (!userId) return json({ error: "unauthorized" }, 401);

  const headers = adminHeaders(key);
  try {
    await removeFiles(url, headers, userId);
    const res = await fetch(`${url}/auth/v1/admin/users/${userId}`, {
      method: "DELETE",
      headers,
    });
    if (!res.ok && res.status !== 404) {
      throw new Error(`delete user ${res.status}: ${await res.text()}`);
    }
  } catch (error) {
    console.error(error);
    return json({ error: "delete_failed" }, 500);
  }
  return json({ deleted: true });
});
