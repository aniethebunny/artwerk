import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.1";

const allowedOrigins = new Set([
  "https://art-werk.vercel.app",
  "http://localhost:3000",
  "http://127.0.0.1:3000",
]);

function headersFor(origin: string | null) {
  return {
    "Access-Control-Allow-Origin": origin && allowedOrigins.has(origin) ? origin : "https://art-werk.vercel.app",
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
  const headers = headersFor(origin);

  if (origin && !allowedOrigins.has(origin)) return response({ error: "Origin not allowed." }, 403, headers);
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return response({ error: "Method not allowed." }, 405, headers);

  let publicCopyPath: string | null = null;
  let serviceClient: ReturnType<typeof createClient> | null = null;
  try {
    const url = Deno.env.get("SUPABASE_URL");
    const publishableKey = Deno.env.get("SUPABASE_ANON_KEY") ?? Deno.env.get("SUPABASE_PUBLISHABLE_KEY");
    const authorization = req.headers.get("authorization");

    if (!url || !publishableKey || !authorization) {
      return response({ error: "Authentication required." }, 401, headers);
    }

    const userClient = createClient(url, publishableKey, {
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authorization } },
    });

    const { data: authData, error: authError } = await userClient.auth.getUser();
    if (authError || !authData.user) return response({ error: "A valid user session is required." }, 401, headers);

    const { data: adminRole, error: roleError } = await userClient
      .from("user_roles")
      .select("role")
      .eq("user_id", authData.user.id)
      .eq("role", "admin")
      .maybeSingle();

    if (roleError) throw roleError;
    if (!adminRole) return response({ error: "Administrator access required." }, 403, headers);

    const payload = await req.json();
    const type = payload.type;
    const id = String(payload.id ?? "");
    const decision = payload.decision;

    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(id)) {
      return response({ error: "A valid record ID is required." }, 400, headers);
    }
    if (!["approved", "rejected"].includes(decision)) {
      return response({ error: "Decision must be approved or rejected." }, 400, headers);
    }
    if (!["artist_application", "artwork"].includes(type)) {
      return response({ error: "Unsupported review type." }, 400, headers);
    }

    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? Deno.env.get("SUPABASE_SECRET_KEY");

    // Prepare the public image before approving the database record. If the RPC
    // fails, the copied public object is removed as a compensating action.
    if (type === "artwork" && decision === "approved") {
      if (!serviceKey) {
        return response({ error: "Server storage credentials are not configured. Artwork was not approved." }, 503, headers);
      }

      serviceClient = createClient(url, serviceKey, {
        auth: { persistSession: false, autoRefreshToken: false },
      });

      const { data: artwork, error: artworkError } = await serviceClient
        .from("artworks")
        .select("id,artist_id,image_path,approval_status")
        .eq("id", id)
        .maybeSingle();

      if (artworkError) throw artworkError;
      if (!artwork) return response({ error: "Artwork not found." }, 404, headers);
      const artworkRecord = artwork as {
        id: string;
        artist_id: string;
        image_path: string | null;
        approval_status: string;
      };
      if (artworkRecord.approval_status !== "pending") {
        return response({ error: "Only pending artwork can be approved." }, 409, headers);
      }

      if (artworkRecord.image_path) {
        const { data: artist, error: artistError } = await serviceClient
          .from("artists")
          .select("user_id")
          .eq("id", artworkRecord.artist_id)
          .maybeSingle();

        if (artistError) throw artistError;
        const artistRecord = artist as { user_id: string } | null;
        if (!artistRecord || !artworkRecord.image_path.startsWith(artistRecord.user_id + "/")) {
          return response({ error: "Artwork image path does not match its artist owner." }, 422, headers);
        }

        const { data: image, error: downloadError } = await serviceClient.storage
          .from("artwork-pending")
          .download(artworkRecord.image_path);

        if (downloadError || !image) {
          return response({ error: "The private artwork image is missing. The artwork was not approved." }, 422, headers);
        }

        const { error: uploadError } = await serviceClient.storage
          .from("artwork-public")
          .upload(artworkRecord.image_path, image, {
            contentType: image.type || "application/octet-stream",
            cacheControl: "3600",
            upsert: true,
          });

        if (uploadError) throw uploadError;
        publicCopyPath = artworkRecord.image_path;
      }
    }

    const rpc = type === "artist_application"
      ? await userClient.rpc("admin_review_artist_application", {
          p_application_id: id,
          p_decision: decision,
        })
      : await userClient.rpc("admin_review_artwork", {
          p_artwork_id: id,
          p_decision: decision,
        });

    if (rpc.error || (type === "artwork" && rpc.data !== true)) {
      if (publicCopyPath && serviceClient) {
        const cleanup = await serviceClient.storage.from("artwork-public").remove([publicCopyPath]);
        if (cleanup.error) console.error("Could not roll back public artwork image:", cleanup.error);
        publicCopyPath = null;
      }
      if (!rpc.error) return response({ error: "Artwork was not pending or could not be reviewed." }, 409, headers);
      const status = rpc.error.code === "42501" ? 403 : rpc.error.code === "P0002" ? 404 : 400;
      return response({ error: status === 403 ? "Administrator access required." : rpc.error.message }, status, headers);
    }

    if (publicCopyPath && serviceClient) {
      const cleanup = await serviceClient.storage.from("artwork-pending").remove([publicCopyPath]);
      if (cleanup.error) console.error("Approved artwork, but pending image cleanup failed:", cleanup.error);
    }

    return response({ data: rpc.data }, 200, headers);
  } catch (error) {
    if (publicCopyPath && serviceClient) {
      const cleanup = await serviceClient.storage.from("artwork-public").remove([publicCopyPath]);
      if (cleanup.error) console.error("Could not roll back public artwork image after review failure:", cleanup.error);
    }
    console.error("admin-review failed:", error);
    return response({ error: "Unable to process this review." }, 500, headers);
  }
});