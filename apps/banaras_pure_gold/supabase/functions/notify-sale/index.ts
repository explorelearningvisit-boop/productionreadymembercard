import { createClient } from "npm:@supabase/supabase-js@2";
import { SignJWT, importPKCS8 } from "npm:jose@5";

const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const webhookSecret = Deno.env.get("BPG_WEBHOOK_SECRET") ?? "";
const firebaseProjectId = Deno.env.get("FIREBASE_PROJECT_ID") ?? "";
const firebaseServiceAccountJson =
  Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON") ?? "";

async function getFirebaseAccessToken(): Promise<string> {
  if (!firebaseServiceAccountJson || !firebaseProjectId) {
    throw new Error("Firebase service account configuration is missing");
  }

  const serviceAccount = JSON.parse(firebaseServiceAccountJson);
  const privateKey = await importPKCS8(serviceAccount.private_key, "RS256");
  const now = Math.floor(Date.now() / 1000);
  const assertion = await new SignJWT({
    scope: "https://www.googleapis.com/auth/firebase.messaging",
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(serviceAccount.client_email)
    .setSubject(serviceAccount.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt(now)
    .setExpirationTime(now + 3600)
    .sign(privateKey);

  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });

  if (!response.ok) {
    throw new Error("Firebase OAuth token request failed");
  }
  const payload = await response.json();
  return payload.access_token as string;
}

Deno.serve(async (request: Request) => {
  if (request.method !== "POST") {
    return new Response("Method not allowed", { status: 405 });
  }

  if (!webhookSecret ||
      request.headers.get("x-bpg-webhook-secret") !== webhookSecret) {
    return new Response("Unauthorized", { status: 401 });
  }

  if (!supabaseUrl || !serviceRoleKey) {
    return new Response("Server configuration missing", { status: 500 });
  }

  try {
    const payload = await request.json();
    const event = payload.record;
    if (payload.type !== "INSERT" ||
        payload.table !== "sale_events" ||
        event?.event_type !== "sale.created") {
      return new Response("Ignored", { status: 202 });
    }

    const admin = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { data: devices, error: deviceError } = await admin
      .from("devices")
      .select("fcm_token")
      .eq("organization_id", event.organization_id);

    if (deviceError) throw deviceError;
    if (!devices || devices.length === 0) {
      return new Response("No registered devices", { status: 202 });
    }

    const accessToken = await getFirebaseAccessToken();
    const amount = (Number(event.total_paise) / 100).toLocaleString("en-IN", {
      style: "currency",
      currency: "INR",
      maximumFractionDigits: 2,
    });
    const title = "New sale · Banaras Pure Gold";
    const body = amount + " · " + (event.customer_name || "Walk-in customer");

    const results = await Promise.all(
      devices.map(async (device: { fcm_token: string }) => {
        const response = await fetch(
          "https://fcm.googleapis.com/v1/projects/" +
            firebaseProjectId + "/messages:send",
          {
            method: "POST",
            headers: {
              authorization: "Bearer " + accessToken,
              "content-type": "application/json",
            },
            body: JSON.stringify({
              message: {
                token: device.fcm_token,
                notification: { title, body },
                data: {
                  event: "sale.created",
                  sale_id: String(event.sale_id),
                  total_paise: String(event.total_paise),
                  received_paise: String(event.received_paise),
                },
                android: {
                  priority: "high",
                  notification: {
                    channel_id: "banaras_sales",
                    sound: "default",
                  },
                },
              },
            }),
          },
        );
        return response.ok;
      }),
    );

    const sent = results.filter(Boolean).length;
    return Response.json({
      ok: true,
      registered_devices: devices.length,
      sent,
      failed: devices.length - sent,
    });
  } catch (error) {
    console.error("Sale push dispatch failed", error);
    return new Response("Push dispatch failed", { status: 500 });
  }
});
