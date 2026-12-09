// Solución Ya: configuración y utilidades compartidas por todas las páginas de la app.
// La clave publicable es pública por diseño: la seguridad la dan las reglas (RLS) de la base.
const SUPABASE_URL = "https://snftrhdwvgkdasgyefkv.supabase.co";
const SUPABASE_KEY = "sb_publishable_xr34KcdS0nBbHhFzofEuhA_S7bouLlu";

const sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_KEY);

const TRADES = [
  { id: "aire-acondicionado", name: "Aire acondicionado", short: "Aire", emoji: "❄️" },
  { id: "electricista", name: "Electricista", short: "Electricista", emoji: "⚡" },
  { id: "piletero", name: "Piletero", short: "Piletero", emoji: "🏊" },
  { id: "plomero", name: "Plomero", short: "Plomero", emoji: "🔧" },
  { id: "heladeras", name: "Técnico de heladeras", short: "Heladeras", emoji: "🧊" },
  { id: "jardinero", name: "Jardinero / parquista", short: "Jardinero", emoji: "🌿" },
  { id: "fumigacion", name: "Fumigación", short: "Fumigación", emoji: "🦟" }
];
const tradeById = (id) => TRADES.find((t) => t.id === id);

const ZONES = {
  "Zona Norte": ["Vicente López", "San Isidro", "Tigre", "San Fernando", "San Martín", "Escobar", "Pilar", "Malvinas Argentinas"],
  "CABA": ["CABA · Belgrano, Núñez, Saavedra", "CABA · Palermo, Colegiales, Chacarita", "CABA · Recoleta, Retiro, Centro",
    "CABA · Caballito, Almagro, Villa Crespo", "CABA · Devoto, Urquiza, Villa del Parque", "CABA · Flores, Floresta, Liniers",
    "CABA · Barracas, Boedo, Pompeya"]
};
function zoneOptions(selected) {
  return '<option value="">Elegí tu zona</option>' + Object.entries(ZONES).map(([g, list]) =>
    `<optgroup label="${g}">${list.map((z) => `<option${z === selected ? " selected" : ""}>${esc(z)}</option>`).join("")}</optgroup>`).join("");
}
const shortZone = (z) => (z || "").replace("CABA · ", "");

// ---------- Utilidades ----------
const $ = (sel, root = document) => root.querySelector(sel);
const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];
function esc(s) {
  return String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}
function initials(name) {
  return (name || "").split(/\s+/).filter(Boolean).slice(0, 2).map((w) => w[0].toUpperCase()).join("") || "🙂";
}
function avatarHtml(p, size = 42) {
  const inner = p && p.avatar_url ? `<img src="${esc(p.avatar_url)}" alt="" loading="lazy">` : esc(initials(p && p.full_name));
  return `<div class="av av-${size}">${inner}</div>`;
}
function timeAgo(iso) {
  const s = Math.max(1, (Date.now() - new Date(iso)) / 1000);
  if (s < 60) return "recién";
  if (s < 3600) return `hace ${Math.floor(s / 60)} min`;
  if (s < 86400) return `hace ${Math.floor(s / 3600)} h`;
  if (s < 604800) return `hace ${Math.floor(s / 86400)} d`;
  return new Date(iso).toLocaleDateString("es-AR", { day: "numeric", month: "short" });
}
function money(n) {
  return n == null ? "" : "$ " + Number(n).toLocaleString("es-AR", { maximumFractionDigits: 0 });
}
// Presupuesto de una postulación: precio fijo o rango estimado
function quoteText(a) {
  if (!a) return "";
  if (a.quote_type === "visit") return money(a.initial_quote);
  return a.quote_type === "range" && a.quote_max ? `${money(a.initial_quote)} – ${money(a.quote_max)}` : money(a.initial_quote);
}
function quoteLabel(a) {
  if (!a) return "";
  if (a.quote_type === "visit") return a.visit_credited ? "🔍 Visita (se descuenta)" : "🔍 Visita de diagnóstico";
  return a.quote_type === "range" ? "Estimado" : "Precio fijo";
}

// Selector "¿Sabés qué necesitás?" al publicar un pedido
function kindPickerHtml() {
  return `<div class="f"><div class="f-label">¿Sabés qué hay que hacer?</div>
    <div class="kind-pick" role="radiogroup" aria-label="Tipo de pedido">
      <button type="button" class="kind" role="radio" data-kind="job" aria-checked="true">
        <span class="k-ic">🛠️</span><b>Sé lo que necesito</b><small>Ej: instalar un split, cambiar un disyuntor</small></button>
      <button type="button" class="kind diag" role="radio" data-kind="diag" aria-checked="false">
        <span class="k-ic">🔍</span><b>Necesito un diagnóstico</b><small>Ej: "mi aire no enfría". Un profesional va, revisa y te dice qué tiene</small></button>
    </div>
    <p class="alert diag-info small" data-kind-info hidden>🔍 Los profesionales te ofrecen una <b>visita de diagnóstico a precio fijo</b>, que pagás por la app. Después te pasan el presupuesto del arreglo, y muchos te descuentan la visita si lo hacés con ellos.</p></div>`;
}
function bindKindPicker(root) {
  let diag = false;
  root.querySelectorAll("[data-kind]").forEach((b) => b.addEventListener("click", () => {
    diag = b.dataset.kind === "diag";
    root.querySelectorAll("[data-kind]").forEach((x) => x.setAttribute("aria-checked", String(x === b)));
    root.querySelector("[data-kind-info]").hidden = !diag;
  }));
  return () => diag;
}
function toast(msg, ms = 2800) {
  const t = document.createElement("div");
  t.className = "toast"; t.setAttribute("role", "status"); t.textContent = msg;
  document.body.appendChild(t);
  setTimeout(() => t.remove(), ms);
}
function friendlyError(err) {
  const m = (err && (err.message || err.error_description || String(err))) || "";
  if (/Invalid login credentials/i.test(m)) return "Email o contraseña incorrectos.";
  if (/Email not confirmed/i.test(m)) return "Todavía no confirmaste tu email. Revisá tu casilla (y la carpeta de spam).";
  if (/already registered|already been registered/i.test(m)) return "Ya hay una cuenta con ese email. Probá ingresar.";
  if (/private_contacts_dni_unique|duplicate key.*dni/i.test(m)) return "Ese DNI ya está registrado en otra cuenta.";
  if (/private_contacts_adult/i.test(m)) return "Tenés que ser mayor de 18 años.";
  if (/verifications_one_pending/i.test(m)) return "Ya tenés una verificación en revisión.";
  if (/identidad verificada/i.test(m)) return "Necesitás tener la identidad verificada para postularte. Te avisamos cuando te aprobemos.";
  if (/rate limit|too many/i.test(m)) return "Demasiados intentos. Esperá unos minutos y probá de nuevo.";
  if (/Password should be/i.test(m)) return "La contraseña tiene que tener al menos 8 caracteres.";
  if (/Failed to fetch|NetworkError/i.test(m)) return "No hay conexión. Revisá tu internet y probá de nuevo.";
  return "Algo salió mal. Probá de nuevo en un rato.";
}

// ---------- Sesión ----------
let ME = null; // { user, profile }
async function loadMe() {
  const { data: { session } } = await sb.auth.getSession();
  if (!session) { ME = null; return null; }
  const { data: profile } = await sb.from("profiles").select("*").eq("id", session.user.id).maybeSingle();
  ME = { user: session.user, profile };
  return ME;
}
async function requireLogin() {
  if (!ME) { location.href = "ingresar.html?volver=" + encodeURIComponent(location.pathname.split("/").pop() + location.search); return false; }
  return true;
}

// ---------- Subida de imágenes (se comprimen antes de subir) ----------
async function compressImage(file, maxSide = 1600, quality = 0.82) {
  if (!file.type.startsWith("image/")) throw new Error("El archivo no es una imagen");
  const bmp = await createImageBitmap(file);
  const scale = Math.min(1, maxSide / Math.max(bmp.width, bmp.height));
  const c = document.createElement("canvas");
  c.width = Math.round(bmp.width * scale); c.height = Math.round(bmp.height * scale);
  c.getContext("2d").drawImage(bmp, 0, 0, c.width, c.height);
  return await new Promise((res) => c.toBlob(res, "image/jpeg", quality));
}
async function uploadImage(bucket, file, name, opts = {}) {
  const blob = await compressImage(file, opts.maxSide, opts.quality);
  const path = `${ME.user.id}/${name}-${Date.now()}.jpg`;
  const { error } = await sb.storage.from(bucket).upload(path, blob, { contentType: "image/jpeg", upsert: false });
  if (error) throw error;
  return bucket === "media" ? sb.storage.from(bucket).getPublicUrl(path).data.publicUrl : path;
}

// ---------- Barra superior con chat y menú de perfil ----------
function renderTopbar() {
  const bar = document.createElement("header");
  bar.className = "topbar";
  const p = ME && ME.profile;
  const isWorker = p && p.role === "worker";
  const verBadge = !isWorker ? "" :
    p.verification_status === "approved" ? '<em class="badge ver">Verificado</em>' :
    p.verification_status === "pending" ? '<em class="badge pend">En revisión</em>' :
    '<em class="badge brand">Pendiente</em>';
  bar.innerHTML = `
    <div class="topbar-inner">
      <a class="logo" href="index.html" aria-label="Solución Ya, inicio"><span class="logo-mark" aria-hidden="true">🔧</span><span>Solución <b>Ya</b></span></a>
      ${ME ? `
        <a class="icon-btn" href="mensajes.html" aria-label="Mensajes" title="Mensajes">💬</a>
        <button class="icon-btn avatar-btn" id="meBtn" aria-haspopup="menu" aria-expanded="false" aria-label="Mi cuenta">${avatarHtml(p || {}, 38)}</button>
      ` : `
        <a class="btn ghost sm" href="ingresar.html">Ingresar</a>
        <a class="btn sm" href="registro.html">Crear cuenta</a>
      `}
    </div>
    ${ME ? `
    <nav class="menu" id="meMenu" role="menu" hidden>
      <a class="menu-head" href="perfil.html?id=${esc(ME.user.id)}">${avatarHtml(p || {}, 56)}<div><b>${esc((p && p.full_name) || "Mi cuenta")}</b><small>Ver mi perfil ›</small></div></a>
      ${p && !p.onboarding_done ? '<a class="item" role="menuitem" href="registro.html"><span>📝</span><span>Completar mi perfil</span><em class="badge brand">Falta</em></a>' : ""}
      ${isWorker ? `
        <a class="item" role="menuitem" href="perfil.html?id=${esc(ME.user.id)}#publicaciones"><span>📸</span><span>Mis publicaciones</span></a>
        <a class="item" role="menuitem" href="index.html?tab=trabajos"><span>🧰</span><span>Buscar trabajos</span></a>
        <a class="item" role="menuitem" href="registro.html?paso=verificacion"><span>🪪</span><span>Verificación de identidad</span>${verBadge}</a>
      ` : `
        <a class="item" role="menuitem" href="index.html?tab=trabajos&nuevo=1"><span>➕</span><span>Publicar un pedido</span></a>
        <a class="item" role="menuitem" href="index.html?tab=publicaciones"><span>✨</span><span>Ver trabajos de profesionales</span></a>
      `}
      <a class="item" role="menuitem" href="mensajes.html"><span>💬</span><span>Mensajes</span></a>
      ${Install.canOffer() ? '<button class="item" role="menuitem" id="installBtn"><span>📲</span><span>Instalar la app</span></button>' : ""}
      <hr>
      <button class="item" role="menuitem" id="logoutBtn"><span>↩️</span><span>Cerrar sesión</span></button>
    </nav>` : ""}`;
  document.body.prepend(bar);

  if (ME) {
    const btn = $("#meBtn"), menu = $("#meMenu");
    const close = () => { menu.hidden = true; btn.setAttribute("aria-expanded", "false"); };
    btn.addEventListener("click", (e) => { e.stopPropagation(); menu.hidden = !menu.hidden; btn.setAttribute("aria-expanded", String(!menu.hidden)); });
    document.addEventListener("click", (e) => { if (!menu.contains(e.target)) close(); });
    document.addEventListener("keydown", (e) => { if (e.key === "Escape") close(); });
    const ib = $("#installBtn"); if (ib) ib.addEventListener("click", () => { close(); Install.prompt(); });
    $("#logoutBtn").addEventListener("click", async () => { await sb.auth.signOut(); location.href = "index.html"; });
  }
}

// ---------- Política de cancelación ----------
function cancelPolicyLink(text = "Ver política de cancelación") {
  return `<button type="button" class="linkish" data-cancel-policy>${esc(text)}</button>`;
}
function cancelPolicyModal() {
  openModal("Política de cancelación", `
    <p class="muted small" style="margin-bottom:12px">El pago queda retenido en la app hasta que el trabajo está hecho. Si algo se cancela:</p>
    <div class="policy">
      <section><h3>Si cancela el cliente</h3>
        <dl>
          <dt>Con 24 h o más de anticipación</dt><dd>Se le devuelve el trabajo completo. Solo se retiene el cargo de servicio.</dd>
          <dt>Con menos de 24 h</dt><dd>La seña (20 % del trabajo) queda para el profesional. El resto se devuelve.</dd>
          <dt>Si contrató para el mismo día</dt><dd>Tiene 30 minutos después de pagar para cancelar sin seña. Después, aplica la regla de menos de 24 h.</dd>
        </dl></section>
      <section><h3>Si cancela el profesional</h3>
        <dl>
          <dt>Con 24 h o más de anticipación</dt><dd>Se le devuelve todo al cliente, incluido el cargo de servicio.</dd>
          <dt>Con menos de 24 h</dt><dd>Se le devuelve todo al cliente y el profesional recibe una penalización.</dd>
        </dl></section>
      <section><h3>Si el profesional no aparece</h3>
        <dl>
          <dt>Pasada 1 hora del horario acordado</dt><dd>El cliente lo avisa desde la reserva. Se le devuelve todo y el profesional recibe una penalización. El profesional tiene 24 h para rechazar el aviso; en ese caso lo revisa el equipo de Solución Ya.</dd>
        </dl></section>
      <p class="small muted"><b>Penalizaciones:</b> con 3 en 90 días, el profesional no puede postularse a nuevos trabajos hasta que venzan.</p>
    </div>`);
}
document.addEventListener("click", (e) => {
  if (e.target.closest("[data-cancel-policy]")) { e.preventDefault(); cancelPolicyModal(); }
});

// ---------- App instalable (PWA) ----------
const Install = (() => {
  let deferred = null;
  const standalone = () => matchMedia("(display-mode: standalone)").matches || navigator.standalone === true;
  const ua = navigator.userAgent;
  const isIOS = /iphone|ipad|ipod/i.test(ua) || (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
  const isMobile = isIOS || /android/i.test(ua);
  const KEY = "sy_install_dismissed";
  const dismissedRecently = () => Date.now() - Number(localStorage.getItem(KEY) || 0) < 7 * 864e5;

  if ("serviceWorker" in navigator && (location.protocol === "https:" || location.hostname === "localhost")) {
    addEventListener("load", () => navigator.serviceWorker.register("sw.js").catch(() => {}));
  }
  addEventListener("beforeinstallprompt", (e) => { e.preventDefault(); deferred = e; maybeCard(); });
  addEventListener("appinstalled", () => { deferred = null; hideCard(); toast("¡Listo! Ya tenés Solución Ya en tu celular."); });

  function canOffer() { return !standalone() && (!!deferred || isIOS); }

  async function prompt() {
    hideCard();
    if (deferred) {
      deferred.prompt();
      const { outcome } = await deferred.userChoice;
      deferred = null;
      if (outcome !== "accepted") localStorage.setItem(KEY, Date.now());
      return;
    }
    openModal("Instalá Solución Ya", `
      <p class="muted">Tenela en la pantalla de inicio, como cualquier app. Son 3 pasos:</p>
      <ol class="steps">
        <li>Tocá <b>Compartir</b> <span class="kbd">⬆️</span> abajo en Safari.</li>
        <li>Elegí <b>Agregar a inicio</b> <span class="kbd">➕</span>.</li>
        <li>Tocá <b>Agregar</b>. ¡Listo!</li>
      </ol>
      <p class="small muted">Si estás en Chrome o en otra app (Instagram, WhatsApp), primero abrí este link en <b>Safari</b>.</p>`);
  }

  function hideCard() { const c = document.getElementById("installCard"); if (c) c.remove(); }
  function maybeCard() {
    if (!isMobile || !canOffer() || dismissedRecently() || document.getElementById("installCard")) return;
    if (!document.body) return addEventListener("DOMContentLoaded", maybeCard);
    const c = document.createElement("div");
    c.id = "installCard"; c.className = "install-card"; c.setAttribute("role", "region"); c.setAttribute("aria-label", "Instalar la app");
    c.innerHTML = `<img src="icons/icon-192.png" alt="" width="44" height="44">
      <div><b>Instalá Solución Ya</b><small>Abrila desde tu pantalla de inicio, como una app.</small></div>
      <button class="btn sm" id="icGo">Instalar</button><button class="x" id="icX" aria-label="Ahora no">✕</button>`;
    document.body.appendChild(c);
    c.querySelector("#icGo").addEventListener("click", prompt);
    c.querySelector("#icX").addEventListener("click", () => { localStorage.setItem(KEY, Date.now()); hideCard(); });
  }
  // En iPhone no hay aviso automático: mostramos la tarjeta a los pocos segundos.
  if (isIOS) setTimeout(maybeCard, 4000);
  return { canOffer, prompt };
})();

// ---------- Modal simple ----------
function openModal(title, bodyHtml) {
  const m = document.createElement("div");
  m.className = "modal";
  m.innerHTML = `<div class="modal-box" role="dialog" aria-modal="true" aria-label="${esc(title)}">
    <div class="modal-top"><h2>${esc(title)}</h2><button class="x" aria-label="Cerrar">✕</button></div>${bodyHtml}</div>`;
  const close = () => m.remove();
  m.addEventListener("click", (e) => { if (e.target === m) close(); });
  $(".x", m).addEventListener("click", close);
  document.body.appendChild(m);
  return { el: m, close };
}
