import { createClient } from "npm:@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, apikey, content-type" };
const out = (b: unknown, status = 200) => Response.json(b, { status, headers: cors });
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: me } = await db.auth.getUser((req.headers.get("Authorization") ?? "").replace("Bearer ", ""));
  if (me.user?.app_metadata?.role !== "admin") return out({ error: "Maamule kaliya" }, 403);
  const b = await req.json();
  if (b.action === "list") {
    const { data, error } = await db.auth.admin.listUsers({ perPage: 1000 });
    if (error) return out({ error: error.message }, 400);
    return out({ users: data.users.map((u) => ({ id: u.id, username: u.email, name: u.user_metadata?.name ?? "", role: u.app_metadata?.role })) });
  }
  if (b.action === "create") {
    if (!["admin", "officer", "cashier", "treasurer", "subscriber"].includes(b.role)) return out({ error: "Door khaldan" }, 400);
    const { error } = await db.auth.admin.createUser({
      email: b.username, password: b.password, email_confirm: true,
      user_metadata: { name: b.name }, app_metadata: { role: b.role, member_id: b.memberId || null },
    });
    return error ? out({ error: error.message }, 400) : out({ ok: true });
  }
  if (b.action === "delete" && b.id !== me.user.id) {
    const { error } = await db.auth.admin.deleteUser(b.id);
    return error ? out({ error: error.message }, 400) : out({ ok: true });
  }
  return out({ error: "Codsi khaldan" }, 400);
});
