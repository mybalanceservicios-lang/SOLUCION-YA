// Genera el kit de Solución Ya en marketing/salida/:
//   piezas PNG para redes, cartel A4 con QR (PDF + PNG) y el reel en MP4.
// Uso:  cd marketing && npm install && node build.js [--sin-video]
// Requiere Playwright (Chromium) y ffmpeg instalados.
const fs = require("fs");
const path = require("path");
const { spawn } = require("child_process");
const QRCode = require("qrcode");
const { chromium } = require("playwright");

const RAIZ = __dirname;
const SALIDA = path.join(RAIZ, "salida");
const PLANTILLAS = path.join(RAIZ, "plantillas");
const config = JSON.parse(fs.readFileSync(path.join(RAIZ, "config.json"), "utf8"));
const FPS = 30;

const PIEZAS = [
  { archivo: "post-profesionales.html", ancho: 1080, alto: 1080, salida: "post-profesionales.png" },
  { archivo: "post-clientes.html", ancho: 1080, alto: 1080, salida: "post-clientes.png" },
  { archivo: "historia.html", ancho: 1080, alto: 1920, salida: "historia-fundadores.png" },
  { archivo: "cartel-qr.html", ancho: 794, alto: 1123, salida: "cartel-qr-ferreterias.png", escala: 3, pdf: "cartel-qr-ferreterias.pdf" },
];

async function abrir(navegador, pieza, extra = {}) {
  const pagina = await navegador.newPage({
    viewport: { width: pieza.ancho, height: pieza.alto },
    deviceScaleFactor: pieza.escala || 1,
  });
  await pagina.addInitScript((c) => { window.CONFIG = c.config; window.CAPTURA = c.captura; }, extra);
  await pagina.goto("file://" + path.join(PLANTILLAS, pieza.archivo));
  await pagina.evaluate(() => document.fonts.ready);
  return pagina;
}

async function grabarVideo(navegador, cfg) {
  const pieza = { archivo: "video-reel.html", ancho: 1080, alto: 1920 };
  const pagina = await abrir(navegador, pieza, { config: cfg, captura: true });
  const duracion = await pagina.evaluate(() => DURACION);
  const cuadros = Math.round(duracion * FPS);
  const destino = path.join(SALIDA, "reel-profesionales-15s.mp4");

  // Los cuadros van directo a ffmpeg; se agrega una pista de audio muda
  // porque algunas redes rechazan videos sin audio.
  const ff = spawn("ffmpeg", [
    "-y", "-loglevel", "error",
    "-f", "image2pipe", "-framerate", String(FPS), "-i", "-",
    "-f", "lavfi", "-i", "anullsrc=channel_layout=stereo:sample_rate=44100",
    "-shortest", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "medium", "-crf", "18",
    "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", destino,
  ], { stdio: ["pipe", "inherit", "inherit"] });
  const fin = new Promise((ok, mal) => ff.on("close", (c) => (c === 0 ? ok() : mal(new Error("ffmpeg salió con " + c)))));

  for (let i = 0; i < cuadros; i++) {
    await pagina.evaluate((t) => window.render(t), i / FPS);
    const png = await pagina.screenshot({ type: "png" });
    if (!ff.stdin.write(png)) await new Promise((r) => ff.stdin.once("drain", r));
    if (i % FPS === 0) process.stdout.write(`\r  reel: ${Math.round((i / cuadros) * 100)} %`);
  }
  ff.stdin.end();
  await fin;
  process.stdout.write("\r  reel: 100 %\n");

  // portada del reel (cuadro final, con el llamado a la acción)
  await pagina.evaluate((t) => window.render(t), duracion - 0.5);
  await pagina.screenshot({ path: path.join(SALIDA, "reel-portada.png") });
  await pagina.close();
}

(async () => {
  fs.mkdirSync(SALIDA, { recursive: true });
  const qrSvg = await QRCode.toString(config.linkRegistro, {
    type: "svg", errorCorrectionLevel: "M", margin: 0, color: { dark: "#14202E", light: "#FFFFFF" },
  });
  const cfg = { ...config, qrSvg };
  const navegador = await chromium.launch();

  for (const pieza of PIEZAS) {
    const pagina = await abrir(navegador, pieza, { config: cfg, captura: true });
    await pagina.screenshot({ path: path.join(SALIDA, pieza.salida) });
    if (pieza.pdf) {
      await pagina.pdf({ path: path.join(SALIDA, pieza.pdf), format: "A4", printBackground: true, pageRanges: "1" });
    }
    console.log("  listo:", pieza.salida, pieza.pdf ? "+ " + pieza.pdf : "");
    await pagina.close();
  }

  if (!process.argv.includes("--sin-video")) await grabarVideo(navegador, cfg);
  await navegador.close();
  console.log("Kit generado en", SALIDA);
})().catch((e) => { console.error(e); process.exit(1); });
