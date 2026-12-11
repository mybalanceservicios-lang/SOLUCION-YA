# Marketing · solución YA

Logo, piezas para redes, cartel con QR y reel, generados a partir de plantillas HTML.

## Logo (`logo/`)
- **solución** en cursiva script (Kaushan Script): movimiento, algo que se resuelve.
- **YA** en Outfit 900, naranja `#FF5A1F`: urgencia. El contraste es de peso y de color.
- Eslogan de marca: **Viví de tu oficio**. Para la parte de clientes: *El profesional que necesitás, verificado y YA*.
- `pack/`: 35 PNG transparentes (logotipo, isotipo, isotipo mini, isologo horizontal/vertical, con y sin eslogan) en 5 versiones (color, negativo, sobre naranja, mono negro, mono blanco).
- Regenerar: `python3 logo/generar-pack.py "Kaushan Script" && node logo/exportar-pack.js` (desde `marketing/logo`, con otra fuente si se cambia).
- `logo-cursivas.png` y `logo-propuestas.png`: las opciones de cursiva comparadas.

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
