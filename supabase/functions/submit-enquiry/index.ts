import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.1";

const allowedOrigins = new Set([
  "https://art-werk.vercel.app",
  "http://localhost:3000",
  "http://127.0.0.1:3000",
]);

function corsHeaders(origin: string | null) {
  const allowed = origin && allowedOrigins.has(origin) ? origin : "https://art-werk.vercel.app";
  return {
    "Access-Control-Allow-Origin": allowed,
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
    "Content-Type": "application/json",
  };
}

function response(body: unknown, status: number, headers: Record<string, string>) {
  return new Response(JSON.stringify(body), { status, headers });
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("origin");
  const headers = corsHeaders(origin);

  if (origin && !allowedOrigins.has(origin)) return response({ error: "Origin not allowed." }, 403, headers);
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return response({ error: "Method not allowed." }, 405, headers);

  try {
    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? Deno.env.get("SUPABASE_PUBLISHABLE_KEY");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !anonKey || !serviceKey) throw new Error("Server configuration is incomplete.");

    let buyerUserId: string | null = null;
    const authorization = req.headers.get("authorization");
    if (authorization) {
      const token = authorization.replace(/^Bearer\s+/i, "");
      const authClient = createClient(url, anonKey, { auth: { persistSession: false, autoRefreshToken: false } });
      const { data, error } = await authClient.auth.getUser(token);
      if (error || !data.user) return response({ error: "Invalid or expired session." }, 401, headers);
      buyerUserId = data.user.id;
    }

    const payload = await req.json();
    const artworkId = String(payload.artwork_id ?? "");
    const buyerName = String(payload.buyer_name ?? "").trim();
    const buyerEmail = String(payload.buyer_email ?? "").trim().toLowerCase();
    const message = String(payload.message ?? "").trim();
    const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

    if (!uuidPattern.test(artworkId)) return response({ error: "A valid artwork ID is required." }, 400, headers);
    if (buyerName.length < 1 || buyerName.length > 120) return response({ error: "Name must be 1–120 characters." }, 400, headers);
    if (buyerEmail.length > 320 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(buyerEmail)) return response({ error: "A valid email address is required." }, 400, headers);
    if (message.length < 10 || message.length > 5000) return response({ error: "Message must be 10–5000 characters." }, 400, headers);

    const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data: artwork, error: artworkError } = await admin
      .from("artworks")
      .select("id, artist_id")
      .eq("id", artworkId)
      .eq("approval_status", "approved")
      .eq("availability_status", "available")
      .maybeSingle();

    if (artworkError) throw artworkError;
    if (!artwork) return response({ error: "This artwork is not currently available for enquiries." }, 404, headers);

    const since = new Date(Date.now() - 10 * 60 * 1000).toISOString();
    const { count, error: countError } = await admin
      .from("enquiries")
      .select("id", { count: "exact", head: true })
      .eq("buyer_email", buyerEmail)
      .gte("created_at", since);
    if (countError) throw countError;
    if ((count ?? 0) >= 3) return response({ error: "Too many enquiries. Please try again later." }, 429, headers);

    const { data: enquiry, error: insertError } = await admin
      .from("enquiries")
      .insert({
        artwork_id: artwork.id,
        artist_id: artwork.artist_id,
        buyer_user_id: buyerUserId,
        buyer_name: buyerName,
        buyer_email: buyerEmail,
        message,
      })
      .select("id, status, created_at")
      .single();

    if (insertError) throw insertError;
    return response({ data: enquiry }, 201, headers);
  } catch (error) {
    console.error("submit-enquiry failed:", error);
    return response({ error: "Unable to submit your enquiry right now." }, 500, headers);
  }
});