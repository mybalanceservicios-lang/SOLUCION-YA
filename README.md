# Solución Ya

Red social y marketplace de oficios (aire acondicionado, electricistas, pileteros, plomeros, técnicos de heladeras y más) para CABA y Zona Norte.

- 📋 Plan completo del proyecto: [`docs/PLAN.md`](docs/PLAN.md)
- 🗄️ Base de datos (Supabase/Postgres): [`supabase/migrations/`](supabase/migrations/)

## Estado

| Parte | Estado |
|---|---|
| Plan de producto | ✅ |
| Esquema de base de datos + seguridad (RLS) | ✅ cargado en Supabase (región São Paulo) |
| Landing de registro de trabajadores | ✅ `landing/index.html` (conectada a Supabase) |
| App web (`app/`): feed, perfiles, registro con verificación | ✅ primera versión |
| Chat en tiempo real y reservas con pago | ⏳ |
| App para Google Play y App Store | ⏳ |

## Base de datos

- **Tablas:** perfiles, oficios, verificación de identidad (DNI + selfie), feed social (posts, likes, comentarios, seguidores), trabajos publicados, postulaciones con presupuesto inicial, chat con filtro anti-contacto, reservas con pago protegido, pagos, reseñas y lista de espera de trabajadores.
- **Cobro (modelo de reserva):** el cliente paga por la app una reserva del 15 % (7 % comisión de la plataforma + 8 % adelanto para el profesional) y el 85 % en mano. Las visitas de diagnóstico se pagan completas por la app. Todo se configura en la tabla `settings` (`deposit_rate`, `worker_fee_rate`, `client_fee_rate`).
- **Liberación automática** del pago 72 h después de que el trabajador marca el trabajo como terminado.
- **El chat oculta** teléfonos, emails, CBU/CVU/alias, links y redes sociales.

## Landing

`landing/index.html` es una sola página, sin build. Guarda los registros en la tabla `worker_waitlist`.

- **Para medir de dónde viene cada registro**, agregá `?src=` al link. Ejemplo: `?src=ferreteria-olivos` en el QR de una ferretería. Los registros que llegan por la invitación por WhatsApp quedan con `src=referido`.
- **Para ver los registros:** en Supabase, Table Editor → `worker_waitlist`.
- **Para publicarla:** en Netlify, "Import from Git" con este repo. `netlify.toml` ya indica la carpeta.

## App web (`app/`)

| Página | Qué hace |
|---|---|
| `index.html` | Feed principal con pestañas **Trabajos** (pedidos de clientes; los profesionales verificados se postulan con presupuesto) y **Publicaciones** (trabajos hechos por profesionales: me gusta, seguir, ver perfil, pedir presupuesto). Arriba a la derecha: chat y menú de perfil |
| `registro.html` | Inscripción paso a paso. **Profesional:** cuenta → oficios y zona → foto y trabajos → DNI + selfie. **Cliente:** cuenta → zona y DNI. Si la persona lo deja por la mitad, retoma donde quedó |
| `ingresar.html` | Ingreso y recuperación de contraseña |
| `perfil.html?id=` | Perfil con publicaciones, reseñas e información; seguir y pedir presupuesto |
| `mensajes.html` | Postulaciones enviadas y recibidas (el chat en tiempo real viene después) |
| `offline.html` | Se muestra si no hay conexión |
| `admin.html` | Panel de admin (solo rol `admin`): avisos pendientes para mandar por WhatsApp a los profesionales, con el mensaje ya escrito |

**Avisos:** cuando a un profesional lo reservan o le piden un trabajo directo, y cuando a un cliente le llega una postulación, se crea un aviso (tabla `notifications`). Se ve en la app (punto en el ícono de mensajes y lista en Mensajes), queda en cola para email (falta conectar un servicio de envío) y, para los profesionales, aparece en el panel de admin para mandarlo por WhatsApp.

**Estética:** íconos de línea (Lucide, licencia ISC) en vez de emojis; anillo naranja en la foto de los verificados; precios con la tipografía Space Grotesk.

**App instalable (PWA):** `manifest.webmanifest`, íconos en `icons/` y `sw.js`. El service worker trae siempre la versión nueva de la red (se actualiza al instante) y usa la copia guardada solo sin conexión; nunca guarda datos de Supabase. En Android aparece el botón "Instalar"; en iPhone se muestran los pasos (Compartir → Agregar a inicio). También hay "Instalar la app" en el menú de perfil.

**Seguridad:**
- Teléfono, DNI y fecha de nacimiento son privados.
- Un DNI corresponde a una sola cuenta, y hay que ser mayor de 18.
- Las fotos de verificación van a un bucket privado.
- Solo los profesionales verificados pueden postularse.
- El chat oculta los datos de contacto.
