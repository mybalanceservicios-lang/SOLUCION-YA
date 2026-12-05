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
| App (Expo: Android, iOS y web) | ⏳ |

## Base de datos

- **Tablas:** perfiles, oficios, verificación de identidad (DNI + selfie), feed social (posts, likes, comentarios, seguidores), trabajos publicados, postulaciones con presupuesto inicial, chat con filtro anti-contacto, reservas con pago protegido, pagos, reseñas y lista de espera de trabajadores.
- **Comisión:** 5 % la paga el cliente y 5 % el trabajador. Se configura en la tabla `settings`.
- **Liberación automática** del pago 72 h después de que el trabajador marca el trabajo como terminado.
- **El chat oculta** teléfonos, emails, CBU/CVU/alias, links y redes sociales.

## Landing

`landing/index.html` es una sola página, sin build. Guarda los registros en la tabla `worker_waitlist`.

- **Para medir de dónde viene cada registro**, agregá `?src=` al link. Ejemplo: `?src=ferreteria-olivos` en el QR de una ferretería. Los registros que llegan por la invitación por WhatsApp quedan con `src=referido`.
- **Para ver los registros:** en Supabase, Table Editor → `worker_waitlist`.
- **Para publicarla:** en Netlify, "Import from Git" con este repo. `netlify.toml` ya indica la carpeta.
