// Genera todas las versiones del logo de solución YA como SVG vectorial (letras
// convertidas en trazos: no dependen de que la fuente esté instalada) y, a partir
// de esos SVG, los PNG con fondo transparente, los íconos de app y el favicon.
//
// Uso (desde marketing/):  node logo/generar-logos.js
// Salida: logo/svg/, logo/png/, logo/iconos/
const fs = require("fs");
const path = require("path");
const opentype = require("opentype.js");
const { chromium } = require("playwright");

const DIR = __dirname;
const F = (n) => opentype.loadSync(path.join(DIR, "fuentes", n));
const FUENTES = { sol: F("KaushanScript-Regular.ttf"), ya: F("Outfit-Black.ttf"), esl: F("Outfit-SemiBold.ttf") };
const NARANJA = "#FF5A1F", TINTA = "#14202E", BLANCO = "#FFFFFF";
const ESLOGAN = "Viví de tu oficio";

// ---------- texto → trazos ----------
// Devuelve una palabra medida; .en(x, y) la ubica con la línea de base en y.
function palabra(fuente, texto, tam, espaciado = 0) {
  const f = FUENTES[fuente];
  const opciones = { kerning: true, letterSpacing: espaciado };
  const base = f.getPath(texto, 0, 0, tam, opciones).getBoundingBox();
  return {
    x1: base.x1, x2: base.x2, y1: base.y1, y2: base.y2, ancho: base.x2 - base.x1, alto: base.y2 - base.y1,
    alturaMay: (f.tables.os2.sCapHeight / f.unitsPerEm) * tam,
    en(x, y) { return f.getPath(texto, x - base.x1, y, tam, opciones).toPathData(2); }, // x = borde izquierdo de la tinta
  };
}

// ---------- bloques ----------
// Cada bloque devuelve { ancho, alto, dibujar(x, y, colores) } con (x, y) = esquina superior izquierda.
function logotipo(tam) {
  const s = palabra("sol", "solución", tam), y = palabra("ya", "YA", tam * 0.92, 0.02);
  const hueco = tam * 0.16;
  const arriba = Math.min(s.y1, y.y1), abajo = Math.max(s.y2, y.y2);
  return {
    ancho: s.ancho + hueco + y.ancho, alto: abajo - arriba,
    dibujar(x, top, c) {
      const base = top - arriba;
      return `<path fill="${c.sol}" d="${s.en(x, base)}"/><path fill="${c.ya}" d="${y.en(x + s.ancho + hueco, base)}"/>`;
    },
  };
}
function eslogan(tam) {
  const e = palabra("esl", ESLOGAN, tam);
  return {
    ancho: e.ancho, alto: e.alto,
    dibujar(x, top, c) { return `<path fill="${c.esl}" fill-opacity="${c.eslOpacidad}" d="${e.en(x, top - e.y1)}"/>`; },
  };
}
// Ícono cuadrado con "solución" arriba y "YA" abajo. radio = 0 → esquinas rectas (tiendas).
// escalaContenido < 1 achica las letras para dejar margen (zonas seguras de Android/PWA).
function isotipo(lado, { radio = lado * 0.253, escalaContenido = 1, fondo = true } = {}) {
  const k = escalaContenido;
  const s = palabra("sol", "solución", lado * 0.215 * k), y = palabra("ya", "YA", lado * 0.42 * k, 0.02);
  const hueco = lado * 0.035 * k;
  const total = s.alto + hueco + y.alturaMay;
  return {
    ancho: lado, alto: lado,
    dibujar(x, top, c) {
      const t = top + (lado - total) / 2;
      const baseS = t - s.y1, baseY = t + s.alto + hueco + y.alturaMay;
      return (fondo ? `<rect x="${x}" y="${top}" width="${lado}" height="${lado}" rx="${radio}" fill="${c.caja}"/>` : "") +
        `<path fill="${c.cajaSol}" d="${s.en(x + (lado - s.ancho) / 2, baseS)}"/>` +
        `<path fill="${c.cajaYa}" d="${y.en(x + (lado - y.ancho) / 2, baseY)}"/>`;
    },
  };
}
// Mini ícono: "YA" en un círculo (se lee incluso a 16 px).
function isotipoMini(lado, { forma = "circulo", escalaContenido = 1 } = {}) {
  const y = palabra("ya", "YA", lado * 0.45 * escalaContenido, 0.02);
  return {
    ancho: lado, alto: lado,
    dibujar(x, top, c) {
      const f = forma === "circulo" ? `<circle cx="${x + lado / 2}" cy="${top + lado / 2}" r="${lado / 2}" fill="${c.caja}"/>`
        : forma === "cuadrado" ? `<rect x="${x}" y="${top}" width="${lado}" height="${lado}" fill="${c.caja}"/>` : "";
      return f + `<path fill="${c.miniYa}" d="${y.en(x + (lado - y.ancho) / 2, top + (lado + y.alturaMay) / 2)}"/>`;
    },
  };
}
// Composición: fila o columna de bloques, centrados en el otro eje.
function fila(bloques, hueco, alinear = "centro") {
  const ancho = bloques.reduce((a, b) => a + b.ancho, 0) + hueco * (bloques.length - 1);
  const alto = Math.max(...bloques.map((b) => b.alto));
  return { ancho, alto, dibujar(x, top, c) {
    let cx = x, out = "";
    for (const b of bloques) { out += b.dibujar(cx, alinear === "centro" ? top + (alto - b.alto) / 2 : top, c); cx += b.ancho + hueco; }
    return out;
  } };
}
function columna(bloques, huecos, alinear = "centro") {
  const ancho = Math.max(...bloques.map((b) => b.ancho));
  const hs = Array.isArray(huecos) ? huecos : bloques.slice(1).map(() => huecos);
  const alto = bloques.reduce((a, b) => a + b.alto, 0) + hs.reduce((a, h) => a + h, 0);
  return { ancho, alto, dibujar(x, top, c) {
    let cy = top, out = "";
    bloques.forEach((b, i) => { out += b.dibujar(alinear === "centro" ? x + (ancho - b.ancho) / 2 : x, cy, c); cy += b.alto + (hs[i] || 0); });
    return out;
  } };
}

// ---------- piezas y versiones ----------
const T = 100; // tamaño base de "solución"
const PIEZAS = {
  "logotipo": () => logotipo(T),
  "logotipo-eslogan": () => columna([logotipo(T), eslogan(T * 0.3)], T * 0.2),
  "isotipo": () => isotipo(210),
  "isotipo-mini": () => isotipoMini(210),
  "isologo-horizontal": () => fila([isotipo(210), logotipo(T * 0.9)], 34),
  "isologo-horizontal-eslogan": () => fila([isotipo(210), columna([logotipo(T * 0.9), eslogan(T * 0.27)], T * 0.14, "izq")], 34),
  "isologo-vertical-eslogan": () => columna([isotipo(210), logotipo(T), eslogan(T * 0.3)], [T * 0.3, T * 0.2]),
};
const VERSIONES = {
  "color":         { sol: TINTA,  ya: NARANJA, esl: TINTA,  eslOpacidad: 0.85, caja: NARANJA, cajaSol: BLANCO, cajaYa: TINTA,  miniYa: TINTA,   muestra: "#F6F2EC" },
  "negativo":      { sol: BLANCO, ya: NARANJA, esl: BLANCO, eslOpacidad: 0.85, caja: NARANJA, cajaSol: BLANCO, cajaYa: TINTA,  miniYa: TINTA,   muestra: TINTA },
  "sobre-naranja": { sol: BLANCO, ya: TINTA,   esl: BLANCO, eslOpacidad: 0.92, caja: BLANCO,  cajaSol: TINTA,  cajaYa: NARANJA, miniYa: NARANJA, muestra: NARANJA },
  "mono-negro":    { sol: TINTA,  ya: TINTA,   esl: TINTA,  eslOpacidad: 1,    caja: TINTA,   cajaSol: BLANCO, cajaYa: BLANCO, miniYa: BLANCO,  muestra: "#FFFFFF" },
  "mono-blanco":   { sol: BLANCO, ya: BLANCO,  esl: BLANCO, eslOpacidad: 1,    caja: BLANCO,  cajaSol: TINTA,  cajaYa: TINTA,  miniYa: TINTA,   muestra: TINTA },
};

function svg(bloque, colores, { margen = 0, titulo = "solución YA" } = {}) {
  const w = bloque.ancho + margen * 2, h = bloque.alto + margen * 2;
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w.toFixed(1)} ${h.toFixed(1)}" width="${w.toFixed(0)}" height="${h.toFixed(0)}" role="img" aria-label="${titulo}"><title>${titulo}</title>${bloque.dibujar(margen, margen, colores)}</svg>\n`;
}

// ---------- íconos de app, tiendas y favicon ----------
const c = VERSIONES.color;
const ICONOS = [
  // tiendas: cuadrado completo, sin redondear (App Store y Google Play redondean solos)
  { n: "app-store-1024", px: 1024, s: () => isotipo(1024, { radio: 0, escalaContenido: 0.86 }) },
  { n: "google-play-512", px: 512, s: () => isotipo(512, { radio: 0, escalaContenido: 0.86 }) },
  { n: "apple-touch-icon-180", px: 180, s: () => isotipo(180, { radio: 0, escalaContenido: 0.9 }) },
  // Android adaptativo: frente transparente con el contenido dentro del círculo seguro (66/108); el fondo es naranja liso
  { n: "android-adaptativo-frente-432", px: 432, s: () => isotipo(432, { fondo: false, escalaContenido: 0.62 }) },
  { n: "android-adaptativo-fondo-432", px: 432, s: () => ({ ancho: 432, alto: 432, dibujar: () => `<rect width="432" height="432" fill="${NARANJA}"/>` }) },
  // PWA (app web instalable): mismos nombres que usa app/icons/
  { n: "icon-192", px: 192, s: () => isotipo(192) },
  { n: "icon-512", px: 512, s: () => isotipo(512) },
  { n: "icon-maskable-512", px: 512, s: () => isotipo(512, { radio: 0, escalaContenido: 0.74 }) },
  // favicon: el mini "YA", que se lee a 16 px
  { n: "favicon-16", px: 16, s: () => isotipoMini(210, { escalaContenido: 1.12 }) },
  { n: "favicon-32", px: 32, s: () => isotipoMini(210, { escalaContenido: 1.08 }) },
  { n: "favicon-48", px: 48, s: () => isotipoMini(210) },
];

(async () => {
  for (const d of ["svg", "png", "iconos"]) fs.rmSync(path.join(DIR, d), { recursive: true, force: true }), fs.mkdirSync(path.join(DIR, d));
  const trabajos = [];
  for (const [v, col] of Object.entries(VERSIONES)) {
    for (const [n, crear] of Object.entries(PIEZAS)) {
      const nombre = `solucion-ya-${n}-${v}`;
      const contenido = svg(crear(), col, { margen: 6 });
      fs.writeFileSync(path.join(DIR, "svg", nombre + ".svg"), contenido);
      const esCuadrado = n.startsWith("isotipo");
      trabajos.push({ contenido, destino: path.join(DIR, "png", nombre + ".png"), ancho: esCuadrado ? 1024 : 2400 });
    }
  }
  for (const i of ICONOS) {
    const contenido = svg(i.s(), c);
    fs.writeFileSync(path.join(DIR, "iconos", i.n + ".svg"), contenido);
    trabajos.push({ contenido, destino: path.join(DIR, "iconos", i.n + ".png"), ancho: i.px });
  }
  fs.copyFileSync(path.join(DIR, "iconos", "favicon-32.svg"), path.join(DIR, "iconos", "favicon.svg"));

  // SVG → PNG transparente: la página no tiene fondo y se captura sin él.
  const b = await chromium.launch();
  const p = await b.newPage();
  for (const t of trabajos) {
    const m = t.contenido.match(/viewBox="0 0 ([\d.]+) ([\d.]+)"/);
    const ancho = t.ancho, alto = Math.round((ancho * +m[2]) / +m[1]);
    await p.setViewportSize({ width: ancho, height: alto });
    const sinTam = t.contenido.replace(/ width="\d+" height="\d+"/, ` width="${ancho}" height="${alto}"`);
    await p.setContent(`<!DOCTYPE html><html><head><style>html,body{margin:0;background:transparent}svg{display:block}</style></head><body>${sinTam}</body></html>`);
    await p.screenshot({ path: t.destino, omitBackground: true });
  }
  await b.close();
  console.log(`listo: ${Object.keys(PIEZAS).length * Object.keys(VERSIONES).length} logos (SVG + PNG) y ${ICONOS.length} íconos`);
})().catch((e) => { console.error(e); process.exit(1); });
