// ShopStock — notify-admin Edge Function (plan section 10; Release / Phase 8)
//
// Called by Supabase Database Webhooks:
//   - sales   INSERT  → "Ali sold 2 items · Rs 4,500 · Cash"
//   - products UPDATE → "Low stock: Samsung A12 panel (2 left)" once when the
//                        count crosses the warn-below level downwards.
//
// Sends FCM HTTP v1 notifications to every admin Android device token.
// Secret: FIREBASE_SERVICE_ACCOUNT = the Firebase service-account JSON (string).
// Optional secret: NOTIFY_WEBHOOK_SECRET. If set, the webhook must send it in
// the `x-webhook-secret` header.
//
// Deploy with verify_jwt disabled: the webhook calls this without a user JWT.
//   npx supabase functions deploy notify-admin --no-verify-jwt

const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const WEBHOOK_SECRET = Deno.env.get("NOTIFY_WEBHOOK_SECRET") ?? "";
const FIREBASE_RAW = Deno.env.get("FIREBASE_SERVICE_ACCOUNT") ?? "";

const restHeaders = {
  apikey: SERVICE_KEY,
  Authorization: `Bearer ${SERVICE_KEY}`,
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function money(value: number): string {
  const whole = Number.isInteger(value);
  const text = whole
    ? Math.round(value).toLocaleString("en-US")
    : value.toLocaleString("en-US", {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    });
  return `Rs ${text}`;
}

function b64url(input: Uint8Array | string): string {
  const bytes = typeof input === "string"
    ? new TextEncoder().encode(input)
    : input;
  let bin = "";
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToBytes(pem: string): Uint8Array {
  const clean = pem
    .replace(/-----BEGIN [^-]+-----/g, "")
    .replace(/-----END [^-]+-----/g, "")
    .replace(/\s+/g, "");
  const bin = atob(clean);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

async function getFcmToken(sa: {
  client_email: string;
  private_key: string;
  project_id: string;
}): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = b64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToBytes(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(`${header}.${claims}`),
  );
  const jwt = `${header}.${claims}.${b64url(new Uint8Array(sig))}`;

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });
  if (!res.ok) {
    throw new Error(`FCM auth failed (${res.status})`);
  }
  const data = await res.json();
  return data.access_token;
}

async function adminTokens(): Promise<string[]> {
  const res = await fetch(
    `${SUPABASE_URL}/rest/v1/device_tokens?select=token,profiles!device_tokens_user_id_fkey(role,active)`,
    { headers: restHeaders },
  );
  if (!res.ok) return [];
  const rows = await res.json();
  return (Array.isArray(rows) ? rows : [])
    .filter((r) => {
      const p = Array.isArray(r.profiles) ? r.profiles[0] : r.profiles;
      return p?.role === "admin" && p?.active === true && r.token;
    })
    .map((r) => String(r.token));
}

async function deleteToken(token: string): Promise<void> {
  await fetch(
    `${SUPABASE_URL}/rest/v1/device_tokens?token=eq.${encodeURIComponent(token)}`,
    { method: "DELETE", headers: restHeaders },
  ).catch(() => {});
}

async function sendFcm(
  sa: any,
  token: string,
  accessToken: string,
  title: string,
  body: string,
  data: Record<string, string>,
): Promise<"ok" | "remove" | "error"> {
  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token,
          notification: { title, body },
          data,
          android: {
            priority: "high",
            notification: { channel_id: "shopstock_alerts", sound: "default" },
          },
        },
      }),
    },
  );
  if (res.ok) return "ok";
  const text = await res.text().catch(() => "");
  if (
    res.status === 404 ||
    (res.status === 400 && /UNREGISTERED|INVALID_ARGUMENT/i.test(text))
  ) {
    return "remove";
  }
  console.error("FCM send failed", res.status, text);
  return "error";
}

type Message = {
  title: string;
  body: string;
  data: Record<string, string>;
};

async function buildSaleMessage(record: any): Promise<Message | null> {
  if (record?.voided === true) return null;
  const saleId = String(record.id ?? "");
  if (!saleId) return null;

  const [saleRes, itemsRes, profileRes, methodRes] = await Promise.all([
    fetch(
      `${SUPABASE_URL}/rest/v1/sales?id=eq.${encodeURIComponent(saleId)}&select=total,payment_method_id,sold_by`,
      { headers: restHeaders },
    ),
    fetch(
      `${SUPABASE_URL}/rest/v1/sale_items?sale_id=eq.${encodeURIComponent(saleId)}&select=qty`,
      { headers: restHeaders },
    ),
    fetch(
      `${SUPABASE_URL}/rest/v1/profiles?id=eq.${encodeURIComponent(record.sold_by ?? "")}&select=full_name`,
      { headers: restHeaders },
    ),
    fetch(
      `${SUPABASE_URL}/rest/v1/payment_methods?id=eq.${encodeURIComponent(record.payment_method_id ?? "")}&select=name`,
      { headers: restHeaders },
    ),
  ]);

  const sale = (await saleRes.json().catch(() => []))?.[0] ?? record;
  const items = (await itemsRes.json().catch(() => [])) ?? [];
  const profile = (await profileRes.json().catch(() => []))?.[0] ?? {};
  const method = (await methodRes.json().catch(() => []))?.[0] ?? {};

  const total = Number(sale.total ?? record.total ?? 0);
  const units = items.reduce((sum: number, i: any) => sum + Number(i.qty ?? 0), 0) || 1;
  const employee = String(profile.full_name ?? "Staff");
  const payName = String(method.name ?? "Payment");
  const unitWord = units === 1 ? "item" : "items";
  const title = "New sale";
  const body = `${employee} sold ${units} ${unitWord} · ${money(total)} · ${payName}`;
  return {
    title,
    body,
    data: {
      type: "sale",
      sale_id: saleId,
      click_action: "FLUTTER_NOTIFICATION_CLICK",
    },
  };
}

function buildLowStockMessage(record: any, oldRecord: any): Message | null {
  if (!record || record.active === false) return null;
  const oldQty = Number(oldRecord?.qty ?? 0);
  const newQty = Number(record.qty ?? 0);
  const oldThreshold = Number(oldRecord?.low_stock_threshold ?? 0);
  const newThreshold = Number(record.low_stock_threshold ?? 0);
  if (!(newQty < oldQty)) return null;
  if (!(oldQty > oldThreshold && newQty <= newThreshold)) return null;

  const name = String(record.name ?? "Product");
  const body = newQty <= 0
    ? `Out of stock: ${name}`
    : `Low stock: ${name} (${newQty} left)`;
  return {
    title: "ShopStock",
    body,
    data: {
      type: "low_stock",
      product_id: String(record.id ?? ""),
      click_action: "FLUTTER_NOTIFICATION_CLICK",
    },
  };
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  if (WEBHOOK_SECRET) {
    const got = req.headers.get("x-webhook-secret") ?? "";
    if (got !== WEBHOOK_SECRET) return json({ error: "Not allowed" }, 403);
  }

  try {
    const payload = await req.json();
    const { type, table, record, old_record: oldRecord } = payload ?? {};

    let message: Message | null = null;
    if (table === "sales" && type === "INSERT") {
      message = await buildSaleMessage(record);
    } else if (table === "products" && type === "UPDATE") {
      message = buildLowStockMessage(record, oldRecord);
    }
    if (!message) return json({ sent: 0, skipped: true });

    if (!FIREBASE_RAW) {
      console.log("FIREBASE_SERVICE_ACCOUNT not set; would notify:", message.body);
      return json({ sent: 0, configured: false });
    }

    const sa = JSON.parse(FIREBASE_RAW);
    const accessToken = await getFcmToken(sa);
    const tokens = await adminTokens();
    let sent = 0;
    let removed = 0;
    for (const token of tokens) {
      const result = await sendFcm(
        sa,
        token,
        accessToken,
        message.title,
        message.body,
        message.data,
      );
      if (result === "ok") sent++;
      if (result === "remove") {
        removed++;
        await deleteToken(token);
      }
    }
    return json({ sent, removed });
  } catch (e) {
    console.error("notify-admin error", e);
    return json({ error: "Notification failed" }, 500);
  }
});
