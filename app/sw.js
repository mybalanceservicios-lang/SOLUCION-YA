// Service worker de Solución Ya.
// Estrategia: siempre la versión más nueva de la red (se actualiza al instante);
// la copia guardada solo se usa si no hay conexión. Nunca se guardan datos de Supabase.
const CACHE = "sy-v4";
const SHELL = ["./", "index.html", "registro.html", "ingresar.html", "perfil.html", "mensajes.html", "billetera.html", "chat.html",
  "offline.html", "common.css", "common.js", "manifest.webmanifest", "icons/icon-192.png", "icons/favicon.svg", "brand/solucion-ya-isologo-horizontal-color.svg"];

self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (e) => {
  e.waitUntil(caches.keys()
    .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
    .then(() => self.clients.claim()));
});

self.addEventListener("fetch", (e) => {
  const req = e.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);
  // Datos, login y fotos privadas: siempre directo a Supabase, sin guardar nada.
  if (url.hostname.endsWith("supabase.co")) return;

  const sameOrigin = url.origin === self.location.origin;
  const cdn = /(^|\.)(jsdelivr\.net|googleapis\.com|gstatic\.com)$/.test(url.hostname);
  if (!sameOrigin && !cdn) return;

  e.respondWith((async () => {
    try {
      const res = await fetch(req);
      if (res.ok && (sameOrigin || res.type === "cors")) {
        const copy = res.clone();
        caches.open(CACHE).then((c) => c.put(req, copy));
      }
      return res;
    } catch (err) {
      const hit = await caches.match(req, { ignoreSearch: req.mode === "navigate" });
      if (hit) return hit;
      if (req.mode === "navigate") return caches.match("offline.html");
      throw err;
    }
  })());
});
