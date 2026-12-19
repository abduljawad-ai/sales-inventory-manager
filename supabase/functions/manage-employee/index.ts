// ShopStock — manage-employee Edge Function (plan section 9; Demo 2 / Phase 7)
//
// Verifies the caller is an active admin, then:
//   { action: "create", full_name, username, password }  → new employee login + profile
//   { action: "reset_password", username, password }     → new password for an employee
//
// The service-role key stays in Edge Function secrets (auto-injected by Supabase).
// No third-party imports: plain fetch against GoTrue admin API + PostgREST.

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY") ?? SERVICE_KEY;
const DOMAIN = "shop.local";

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function fail(message: string, status = 400): Response {
  return json({ error: message }, status);
}

const serviceHeaders = {
  apikey: SERVICE_KEY,
  Authorization: `Bearer ${SERVICE_KEY}`,
  "Content-Type": "application/json",
};

async function getCaller(authHeader: string | null): Promise<boolean> {
  if (!authHeader || !authHeader.startsWith("Bearer ")) return false;
  const userRes = await fetch(`${SUPABASE_URL}/auth/v1/user`, {
    headers: { apikey: ANON_KEY, Authorization: authHeader },
  });
  if (!userRes.ok) return false;
  const user = await userRes.json();
  if (!user?.id) return false;

  const profRes = await fetch(
    `${SUPABASE_URL}/rest/v1/profiles?id=eq.${encodeURIComponent(user.id)}&select=role,active`,
    { headers: serviceHeaders },
  );
  if (!profRes.ok) return false;
  const rows = await profRes.json();
  return (
    Array.isArray(rows) &&
    rows.length === 1 &&
    rows[0].role === "admin" &&
    rows[0].active === true
  );
}

async function listAuthUsers(): Promise<any[]> {
  const res = await fetch(
    `${SUPABASE_URL}/auth/v1/admin/users?page=1&per_page=1000`,
    { headers: serviceHeaders },
  );
  if (!res.ok) throw new Error("Could not load accounts.");
  const data = await res.json();
  return Array.isArray(data?.users) ? data.users : [];
}

function cleanUsername(raw: unknown): string {
  return String(raw ?? "").trim().toLowerCase();
}

const USERNAME_RE = /^[a-z0-9][a-z0-9._-]{1,29}$/;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") return fail("Method not allowed.", 405);

  try {
    const allowed = await getCaller(req.headers.get("Authorization"));
    if (!allowed) return fail("Not allowed.", 403);

    let body: Record<string, unknown>;
    try {
      body = await req.json();
    } catch {
      return fail("Something is missing from the request.");
    }

    const action = String(body.action ?? "");
    const password = String(body.password ?? "");

    if (action === "create") {
      const fullName = String(body.full_name ?? "").trim();
      const username = cleanUsername(body.username);
      if (!fullName) return fail("Please enter the employee's name.");
      if (!USERNAME_RE.test(username)) {
        return fail(
          "Username must be 2–30 characters: letters, numbers, dots, dashes or underscores.",
        );
      }
      if (password.length < 6) {
        return fail("Password must be at least 6 characters.");
      }

      const email = `${username}@${DOMAIN}`;
      const users = await listAuthUsers();
      if (users.some((u) => (u.email ?? "").toLowerCase() === email)) {
        return fail("That username is already used.", 409);
      }

      const createRes = await fetch(`${SUPABASE_URL}/auth/v1/admin/users`, {
        method: "POST",
        headers: serviceHeaders,
        body: JSON.stringify({
          email,
          password,
          email_confirm: true,
          user_metadata: { full_name: fullName },
        }),
      });
      const created = await createRes.json().catch(() => ({}));
      if (!createRes.ok || !created?.id) {
        const msg = String(created?.msg ?? created?.message ?? "");
        if (msg.toLowerCase().includes("already")) {
          return fail("That username is already used.", 409);
        }
        if (msg.toLowerCase().includes("password")) {
          return fail("Please use a stronger password (at least 6 characters).");
        }
        return fail("Could not create the login. Please try again.", 500);
      }

      const profileRes = await fetch(`${SUPABASE_URL}/rest/v1/profiles`, {
        method: "POST",
        headers: { ...serviceHeaders, Prefer: "return=minimal" },
        body: JSON.stringify({
          id: created.id,
          full_name: fullName,
          username,
          role: "employee",
          active: true,
        }),
      });
      if (!profileRes.ok) {
        // Roll back the auth user so the username is free again.
        await fetch(
          `${SUPABASE_URL}/auth/v1/admin/users/${created.id}`,
          { method: "DELETE", headers: serviceHeaders },
        ).catch(() => {});
        return fail("Could not save the employee. Please try again.", 500);
      }

      return json({ ok: true, id: created.id, username });
    }

    if (action === "reset_password") {
      const username = cleanUsername(body.username);
      if (!username) return fail("Employee not found.", 404);
      if (password.length < 6) {
        return fail("Password must be at least 6 characters.");
      }
      const email = `${username}@${DOMAIN}`;
      const users = await listAuthUsers();
      const target = users.find(
        (u) => (u.email ?? "").toLowerCase() === email,
      );
      if (!target?.id) return fail("Employee not found.", 404);

      const profRes = await fetch(
        `${SUPABASE_URL}/rest/v1/profiles?id=eq.${encodeURIComponent(target.id)}&select=role`,
        { headers: serviceHeaders },
      );
      const rows = profRes.ok ? await profRes.json() : [];
      if (!Array.isArray(rows) || rows.length !== 1 || rows[0].role !== "employee") {
        return fail("Owner passwords cannot be reset here.", 403);
      }

      const updateRes = await fetch(
        `${SUPABASE_URL}/auth/v1/admin/users/${target.id}`,
        {
          method: "PUT",
          headers: serviceHeaders,
          body: JSON.stringify({ password }),
        },
      );
      if (!updateRes.ok) {
        const data = await updateRes.json().catch(() => ({}));
        const msg = String(data?.msg ?? data?.message ?? "");
        if (msg.toLowerCase().includes("password")) {
          return fail("Please use a stronger password (at least 6 characters).");
        }
        return fail("Could not reset the password. Please try again.", 500);
      }
      return json({ ok: true });
    }

    return fail("Unknown action.", 400);
  } catch (e) {
    // Never leak internals on screen.
    console.error("manage-employee error", e);
    return fail("Something went wrong. Please try again.", 500);
  }
});
