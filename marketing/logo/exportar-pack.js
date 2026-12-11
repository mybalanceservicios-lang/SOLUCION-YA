// Exporta cada versión de pack.html como PNG con fondo transparente (x4) y la lámina completa.
// Uso: node exportar-pack.js
const { chromium } = require("playwright"); const path = require("path"); const fs = require("fs");
(async () => {
  const dir = path.join(__dirname, "pack"); fs.mkdirSync(dir, { recursive: true });
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 2000, height: 1000 }, deviceScaleFactor: 4 });
  await p.goto("file://" + path.join(__dirname, "pack.html")); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(600);
  for (const el of await p.$$("[data-export]")) {
    const n = await el.getAttribute("data-export");
    await el.evaluate((e) => (e.parentElement.dataset.bg = e.parentElement.style.background, e.parentElement.style.background = "transparent"));
    await el.screenshot({ path: path.join(dir, n + ".png"), omitBackground: true });
    await el.evaluate((e) => (e.parentElement.style.background = e.parentElement.dataset.bg));
  }
  await p.setViewportSize({ width: 2000, height: 1000 });
  const lam = await b.newPage({ viewport: { width: 2000, height: 1000 }, deviceScaleFactor: 1 });
  await lam.goto("file://" + path.join(__dirname, "pack.html")); await lam.evaluate(() => document.fonts.ready); await lam.waitForTimeout(600);
  await lam.screenshot({ path: path.join(__dirname, "pack-lamina.png"), fullPage: true });
  await b.close(); console.log("listo:", fs.readdirSync(dir).length, "PNG en", dir);
})();
