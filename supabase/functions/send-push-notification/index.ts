import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

interface NotificationRecord {
  id: string;
  user_id: string;
  title: string;
  body: string;
  type?: string;
  related_report_id?: string | null;
}

function base64UrlEncode(input: Uint8Array | string): string {
  const bytes =
    typeof input === "string" ? new TextEncoder().encode(input) : input;
  let binary = "";
  for (const byte of bytes) {
    binary += String.fromCharCode(byte);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const cleaned = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = atob(cleaned);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

async function getFirebaseAccessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const payload = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      sub: sa.client_email,
      aud: "https://oauth2.googleapis.com/token",
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      iat: now,
      exp: now + 3600,
    }),
  );

  const signingInput = `${header}.${payload}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(signingInput),
  );
  const jwt = `${signingInput}.${base64UrlEncode(new Uint8Array(signature))}`;

  const tokenRes = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });

  if (!tokenRes.ok) {
    const errText = await tokenRes.text();
    throw new Error(`Failed to obtain Firebase OAuth token: ${errText}`);
  }
  const tokenData = await tokenRes.json();
  return tokenData.access_token as string;
}

serve(async (req: Request) => {
  try {
    if (req.method !== "POST") {
      return new Response("Method not allowed", { status: 405 });
    }

    const saRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON");
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!saRaw || !supabaseUrl || !serviceRoleKey) {
      return new Response(
        JSON.stringify({ error: "Missing required environment secrets" }),
        { status: 500, headers: { "Content-Type": "application/json" } },
      );
    }

    const bodyJson = await req.json();
    const record: NotificationRecord | undefined =
      bodyJson?.record ?? bodyJson?.data ?? bodyJson;

    if (!record?.user_id || !record?.title) {
      return new Response(
        JSON.stringify({ skipped: true, reason: "Invalid notification payload" }),
        { status: 200, headers: { "Content-Type": "application/json" } },
      );
    }

    const supabase = createClient(supabaseUrl, serviceRoleKey);
    const { data: tokens, error: tokenErr } = await supabase
      .from("user_push_tokens")
      .select("token")
      .eq("user_id", record.user_id);

    if (tokenErr) {
      throw tokenErr;
    }
    if (!tokens || tokens.length === 0) {
      return new Response(
        JSON.stringify({ skipped: true, reason: "No registered push tokens" }),
        { status: 200, headers: { "Content-Type": "application/json" } },
      );
    }

    const sa = JSON.parse(saRaw) as ServiceAccount;
    const accessToken = await getFirebaseAccessToken(sa);
    const fcmEndpoint = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;

    const staleTokens: string[] = [];
    let sentCount = 0;

    for (const row of tokens) {
      const fcmToken = row.token as string;
      const res = await fetch(fcmEndpoint, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token: fcmToken,
            notification: {
              title: record.title,
              body: record.body ?? "",
            },
            android: {
              priority: "HIGH",
              notification: {
                channel_id: "findit_report_progress",
                icon: "@mipmap/ic_launcher",
              },
            },
            data: {
              notification_id: record.id ?? "",
              related_report_id: record.related_report_id ?? "",
              type: record.type ?? "",
            },
          },
        }),
      });

      if (res.ok) {
        sentCount++;
      } else {
        const errPayload = await res.text();
        if (
          errPayload.includes("UNREGISTERED") ||
          errPayload.includes("INVALID_ARGUMENT")
        ) {
          staleTokens.push(fcmToken);
        }
      }
    }

    if (staleTokens.length > 0) {
      await supabase
        .from("user_push_tokens")
        .delete()
        .in("token", staleTokens);
    }

    return new Response(
      JSON.stringify({
        success: true,
        sent: sentCount,
        cleaned: staleTokens.length,
      }),
      { status: 200, headers: { "Content-Type": "application/json" } },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: String(err) }),
      { status: 500, headers: { "Content-Type": "application/json" } },
    );
  }
});
