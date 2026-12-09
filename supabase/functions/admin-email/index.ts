// Manda por mail al administrador los eventos pendientes (nueva reserva, reclamo, retiro, etc.).
// La llama la base de datos (pg_net) cada vez que hay un evento, y un cron cada 10 minutos por las dudas.
// No recibe datos de afuera: lee los pendientes de la tabla admin_events, así que llamarla de más no hace daño.
//
// Secretos necesarios (Supabase → Edge Functions → Secrets):
//   RESEND_API_KEY  clave de https://resend.com
//   ADMIN_EMAIL     a dónde llegan los avisos
//   MAIL_FROM       opcional; por defecto "Solución Ya <onboarding@resend.dev>"
import { createClient } from "npm:@supabase/supabase-js@2";

const APP_URL = "https://mybalanceservicios-lang.github.io/SOLUCION-YA/app/";

function esc(s: string) {
  return s.replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]!));
}

function html(ev: { title: string; body: string; link: string | null }) {
  const lines = ev.body.split("\n").map((l) => {
    const m = l.match(/^([^:]{2,22}):\s(.*)$/);
    return m ? `<b>${esc(m[1])}:</b> ${esc(m[2])}` : esc(l);
  }).join("<br>");
  const url = APP_URL + (ev.link || "admin.html");
  return `<div style="font-family:Arial,sans-serif;font-size:15px;color:#14202E;max-width:520px">
    <div style="font-size:13px;color:#FF5A1F;font-weight:bold;letter-spacing:.5px">SOLUCIÓN YA · ADMIN</div>
    <h2 style="margin:6px 0 14px">${esc(ev.title)}</h2>
    <p style="line-height:1.6">${lines}</p>
    <p><a href="${url}" style="display:inline-block;background:#FF5A1F;color:#fff;padding:10px 18px;border-radius:10px;text-decoration:none;font-weight:bold">Ver en el panel</a></p>
  </div>`;
}

Deno.serve(async () => {
  const key = Deno.env.get("RESEND_API_KEY");
  const to = Deno.env.get("ADMIN_EMAIL");
  if (!key || !to) return Response.json({ ok: false, reason: "faltan RESEND_API_KEY o ADMIN_EMAIL" });
  const from = Deno.env.get("MAIL_FROM") || "Solución Ya <onboarding@resend.dev>";

  const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: events, error } = await sb.rpc("claim_admin_emails", { p_limit: 20 });
  if (error) return Response.json({ ok: false, error: error.message }, { status: 500 });

  let sent = 0;
  for (const ev of events || []) {
    let status = "sent", err: string | null = null;
    try {
      const r = await fetch("https://api.resend.com/emails", {
        method: "POST",
        headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
        body: JSON.stringify({ from, to: [to], subject: `${ev.title} · Solución Ya`, html: html(ev), text: ev.body }),
      });
      if (!r.ok) { status = "failed"; err = (await r.text()).slice(0, 500); }
    } catch (e) { status = "failed"; err = String(e).slice(0, 500); }
    await sb.from("admin_events").update({ email_status: status, email_error: err, emailed_at: new Date().toISOString() }).eq("id", ev.id);
    if (status === "sent") sent++;
  }
  return Response.json({ ok: true, sent, total: (events || []).length });
});
