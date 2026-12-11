# Marketing · solución YA

Logo, piezas para redes, cartel con QR y reel, generados a partir de plantillas HTML.

## Logo (`logo/`)
- **solución** en cursiva script (Kaushan Script): movimiento, algo que se resuelve.
- **YA** en Outfit 900, naranja `#FF5A1F` (el mismo de la app): urgencia. El contraste es de peso y de color.
- Eslogan de marca: **Viví de tu oficio**. Para la parte de clientes: *El profesional que necesitás, verificado y YA*.
- **Licencias:** Kaushan Script y Outfit tienen licencia SIL Open Font License 1.1, que permite uso comercial y en logos. Las fuentes y sus licencias están en `logo/fuentes/`.

| Carpeta | Contenido |
|---|---|
| `logo/svg/` | 35 SVG vectoriales con las letras convertidas en trazos (no necesitan la fuente instalada). Ideales para la web. |
| `logo/png/` | Los mismos 35 en PNG con fondo transparente (logos de 2400 px de ancho, isotipos de 1024 px). |
| `logo/iconos/` | Íconos de app, tiendas y favicon (ver abajo). |

Piezas: `logotipo`, `logotipo-eslogan`, `isotipo`, `isotipo-mini`, `isologo-horizontal`, `isologo-horizontal-eslogan`, `isologo-vertical-eslogan`.
Versiones: `color` (fondo claro), `negativo` (fondo oscuro), `sobre-naranja`, `mono-negro`, `mono-blanco`.

**Qué ícono va en cada lugar**
- **Favicon (pestaña del navegador):** el mini "YA" en círculo (`favicon.ico`, `favicon.svg`, `favicon-16/32/48.png`). El ícono completo no se lee a 16–32 px.
- **App Store:** `app-store-1024.png`, cuadrado y sin esquinas redondeadas (la tienda las redondea).
- **Google Play:** `google-play-512.png`, cuadrado y sin redondear.
- **Android (ícono adaptativo):** `android-adaptativo-frente-432.png` (transparente, con el contenido dentro del círculo seguro) + fondo naranja liso `#FF5A1F` (`android-adaptativo-fondo-432.png`).
- **iPhone (agregar a inicio):** `apple-touch-icon-180.png`.
- **App web instalable (PWA):** `icon-192.png`, `icon-512.png`, `icon-maskable-512.png` (los mismos nombres que `app/icons/`).

Regenerar todo: `cd marketing && npm install && node logo/generar-logos.js`.
`logo-cursivas.png` y `logo-propuestas.png` muestran las opciones de cursiva que se compararon.
`logo/control-transparencia.png` muestra los PNG reales sobre fondo cuadriculado, oscuro y naranja, y los íconos a 16, 32 y 48 px.

## Kit (`salida/`)
| Archivo | Uso |
|---|---|
| `post-profesionales.png` | Feed 1080×1080 para sumar técnicos |
| `post-clientes.png` | Feed 1080×1080 para clientes |
| `historia-fundadores.png` | Historia 1080×1920 (márgenes seguros) |
| `cartel-qr-ferreterias.pdf` / `.png` | Cartel A4 con QR para mostradores |
| `reel-profesionales-15s.mp4` | Reel/Short/TikTok 9:16, 15 s, 30 fps |

Regenerar: `cd marketing && npm install && node build.js` (necesita Playwright y ffmpeg).

**Antes de imprimir el cartel:** revisá `linkRegistro` en `config.json`; el QR apunta ahí.
