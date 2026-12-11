# Solución Ya: plan de proyecto

**Lanzamiento:** CABA y Zona Norte (Vicente López, San Isidro, Tigre, San Fernando, San Martín)
**Fecha del plan:** diciembre 2026 · **Lanzamiento objetivo:** ~15 de enero de 2027 (Google Play, App Store y web)

---

## 1. Qué es

Una app donde los trabajadores de oficios **verificados** muestran su trabajo, publican y reciben pedidos. La gente los contrata y paga **dentro de la app**, con el dinero retenido hasta que el trabajo está terminado (modelo tipo Airbnb).

Fuera de alcance por ahora: **compra y venta de herramientas** (por el riesgo de que se vendan herramientas robadas).

---

## 2. Oficios para el lanzamiento (verano)

| Prioridad | Oficio | Por qué |
|---|---|---|
| 1 | **Aire acondicionado** (instalación, carga de gas, service) | Pico absoluto en dic–feb |
| 1 | **Electricista** | Sobrecargas y cortes por los aires; demanda todo el año |
| 1 | **Piletero** (mantenimiento, limpieza, bombas, filtros) | Zona Norte está llena de piletas |
| 1 | **Plomero** | Es la base del modo emergencia |
| 2 | **Técnico de heladeras y freezers** | Se rompen con el calor y es urgente |
| 2 | **Jardinero / parquista** | Fuerte en ZN, trabajo recurrente (cliente fijo) |
| 3 | **Fumigación / control de plagas** | Mosquitos y cucarachas en verano |
| Después | Albañil, pintor, gasista matriculado, cerrajero, técnico de lavarropas | Para el otoño y para ampliar el modo emergencia |

**Recomendación:** salir con los 4 de prioridad 1 + heladeras. Pocos oficios, pero con muchos trabajadores en cada uno.

---

## 3. Usuarios

- **Trabajador:** perfil verificado, portafolio, publicaciones, postulaciones, cobros.
- **Cliente:** publica lo que necesita o pide una urgencia, elige, paga y califica.
- **Admin (vos):** aprobación de verificaciones, disputas, moderación, métricas.

---

## 4. Verificación de identidad (obligatoria para trabajadores)

1. **Foto del DNI** (frente y dorso).
2. **Selfie con prueba de vida** (mover la cabeza o parpadear) y comparación contra la foto del DNI.
3. **Validación contra RENAPER** (que el DNI exista y coincida). Se hace con un proveedor que ya tiene la integración: MetaMap, VU, Didit, Veriff o similares. Hay que comparar precio por verificación.
4. **Opcional, con insignia extra:**
   - Certificado de antecedentes penales (Registro Nacional de Reincidencia). Lo sube el trabajador. Genera **mucha** confianza porque entra a casas.
   - Matrícula, cuando aplica (gasistas, electricistas matriculados).
   - Monotributo activo (para poder facturar).

**Insignias del perfil:** ✅ Identidad verificada · 🛡️ Antecedentes OK · 📜 Matriculado · ⚡ Responde rápido · 🏆 +50 trabajos

> Los datos de DNI y las selfies son datos sensibles (Ley 25.326 de Protección de Datos Personales). Se guardan cifrados, con acceso restringido, y hay que tener una política de privacidad clara.

---

## 5. Cómo se contrata: dos modos

### Modo A: "Publicar un trabajo" (tu idea: feed y postulaciones)
1. El cliente publica: descripción, fotos o audio, barrio y fecha deseada. **No pone precio** (la gente no sabe cuánto cuesta).
2. La publicación aparece en un **feed para trabajadores**, con filtros por oficio, zona, distancia y fecha.
3. Los trabajadores **se postulan** con una mini presentación (su perfil funciona como CV), un **presupuesto**: *estimado* "entre $X y $Y" (si hay que ver el trabajo; el máximo hasta 3 veces el mínimo) o *precio fijo* (si ya está claro qué hacer), más su disponibilidad.
   - **Pedidos de diagnóstico** ("mi aire no enfría"): al publicar, el cliente elige *Sé lo que necesito* o *Necesito un diagnóstico*. Los de diagnóstico se ven distintos en el feed (etiqueta violeta 🔍 DIAGNÓSTICO y filtro "Solo diagnóstico"). El trabajador ofrece una **visita de diagnóstico a precio fijo** (ej. $15.000), que es una reserva aparte y **se paga completa en la app** (con la comisión del 7 %). Puede marcar "si me contrata el arreglo, le descuento la visita", lo que además incentiva a cerrar el arreglo por la app. Después de la visita manda el presupuesto del arreglo, que es una segunda reserva ligada a la visita.
4. El cliente compara postulaciones (precio, estrellas, insignias, portafolio) y **elige a quién hablarle**.
5. Chat dentro de la app, presupuesto final y **reserva con pago**.

Sirve para trabajos planificados: instalar un split, cambiar el tablero, poner en marcha la pileta.

### Modo B: "Urgente" (tipo PedidosYa de oficios)
1. El cliente toca **🚨 Urgente**, elige el oficio ("se me inundó el baño" → plomero) y confirma la ubicación.
2. Se avisa a los trabajadores **disponibles ahora** dentro de un radio (tienen un botón "Disponible para urgencias").
3. El primero en aceptar, o el cliente eligiendo entre los 2 o 3 que aceptaron, ve el **precio de visita de urgencia**, que es fijo y más alto.
4. El cliente paga la visita, sigue al trabajador en el mapa, y en el lugar se cotiza el resto **por la app**.

Sirve para inundaciones, cortes de luz, la heladera que no enfría o el aire que no anda con 38°.

**Las dos formas conviven:** en la pantalla principal del cliente hay dos botones, "Publicar trabajo" y "🚨 Urgente". Recomiendo lanzar primero el **modo A** (más fácil de operar) y sumar el **modo B** cuando haya suficientes trabajadores por zona.

### Publicaciones de los trabajadores (la parte "social")
- Feed con fotos y videos de **antes y después**, consejos ("¿cada cuánto limpiar el filtro del aire?") y promociones ("service de aire a precio de temporada").
- Likes, comentarios y seguir trabajadores.
- Cada publicación lleva a su perfil y a "Contratar".

---

## 6. Pago protegido (modelo Airbnb)

**Flujo:**
1. El cliente acepta el presupuesto y **paga en la app**.
2. El dinero queda **retenido**.
3. El trabajador hace el trabajo y lo marca como "Terminado", con fotos del resultado.
4. El cliente confirma, o se libera **automáticamente a las 48–72 h** si no hay reclamo.
5. Se **libera el pago** al trabajador, menos la comisión.
6. Si hay problema, se abre una **disputa** que revisás vos con las fotos y el chat.

**Casos especiales que hay que resolver:**
- **Materiales:** muchos trabajos necesitan comprar materiales antes. Se permite un **anticipo para materiales** (por ejemplo, hasta 30–50 %) que se libera al aceptar, y el resto al terminar.
- **El presupuesto cambia en el lugar:** el trabajador manda un "presupuesto adicional" por la app, el cliente lo aprueba y paga la diferencia.
- **Cancelaciones (ya en la base de datos, se ve en la app con "Ver política de cancelación"):**
  - Cliente cancela con ≥ 24 h: se le devuelve la reserva menos la comisión.
  - Cliente cancela con < 24 h: **la reserva queda para el profesional** (menos la comisión).
  - **Contratado para el mismo día** (reservado con < 24 h de anticipación): el cliente tiene **30 min después de pagar** para cancelar y recuperar la reserva (menos la comisión); después aplica la regla de < 24 h.
  - Profesional cancela con ≥ 24 h: se devuelve toda la reserva, sin penalización. Con < 24 h: se devuelve toda la reserva y **penalización**.
  - **Profesional no aparece:** pasada 1 h del horario, el cliente lo avisa; si el profesional no lo rechaza en 24 h, se devuelve toda la reserva y hay **penalización**. Si lo rechaza, pasa a reclamo y lo resuelve un admin.
  - **3 penalizaciones en 90 días:** no puede postularse hasta que venzan.
  - Todos los valores (24 h, 15 %, 7 %, 30 min, 3 en 90 días) son configurables sin tocar código.
  - Las comisiones de cada reserva quedan fijas al crearla: si se cambia el porcentaje, no afecta reservas ya hechas.

**Cobro (decidido el 10/12): modelo de reserva**
- El cliente paga por la app una **reserva del 15 %** del trabajo:
  - **7 %** es la comisión de Solución Ya.
  - **8 %** es un **adelanto para el profesional**, que se libera cuando el trabajo está hecho.
- El **85 % restante** se lo paga el cliente al profesional **en mano**.
- **Visitas de diagnóstico:** se pagan completas por la app, con la misma comisión del 7 %.
- Ejemplo: trabajo de $100.000 → el cliente paga $15.000 por la app y $85.000 en mano. Solución Ya se queda $7.000 (menos lo que cobre Mercado Pago sobre los $15.000) y el profesional cobra $93.000 en total.
- Ventaja: la comisión se cobra por adelantado y la reserva funciona como seña para las cancelaciones. Riesgo: la app solo "protege" el 15 %; el resto depende del trato en persona. Las reseñas y la garantía siguen atadas a reservar por la app.
- Hay que confirmar con un contador el IVA sobre la comisión y cómo se factura.
- Todo es configurable en la tabla `settings` (`deposit_rate`, `worker_fee_rate`).

**Implementación en Argentina (importante):**
- **No conviene retener la plata en una cuenta propia:** custodiar fondos de terceros puede requerir registrarse como proveedor de servicios de pago (PSP) ante el BCRA.
- Hay que usar un procesador que ya resuelva esto, como **Mercado Pago Marketplace** (pagos divididos, comisión automática para la plataforma, liberación del dinero). Hay que confirmar con ellos las opciones de retención y liberación diferida. Hay que evaluar alternativas.
- **Antes de cobrar el primer peso:** consultar a un contador o abogado sobre facturación (monotributo de los trabajadores, cómo factura la plataforma su comisión, ARCA) y términos y condiciones.

---

### Chat (hecho el 10/12)
- Texto, **fotos y videos**. Teléfonos, alias, CBU y redes ocultos hasta reservar.
- **Pedidos de diagnóstico:** antes de reservar el arreglo, la app pregunta "¿Pudieron obtener un diagnóstico concreto?". Si es **Sí**, se carga el **precio pactado** y pasa a la reserva del arreglo. Si es **No**, se cierra la visita.
- **"Solicitar un nuevo trabajo"** desde el chat con un profesional que ya te hizo un trabajo: le llega por privado (pedido directo), para volver a contratarlo por la app.
- **Favoritos:** guardar profesionales para volver a contratarlos.
- **Cómo quedó:** cada postulación tiene su chat (`chat.html?a=…`), en tiempo real. Arriba hay un panel que dice qué sigue: reservar, pagar la reserva (alias + "Ya transferí"), "Tuve un problema", "No vino", cancelar, "Completar trabajo" (el profesional sube fotos y se publica en su perfil como "Trabajo hecho para: María G."), calificar con 4 puntajes (libera el pago) y "Volver a contratar". En el chat aparecen tarjetas de reserva, diagnóstico, trabajo terminado, reseña y pedido nuevo. Las fotos y videos del chat son privados (solo las ven los dos).
- En el feed y en el perfil, cada trabajo hecho por la app muestra "Trabajo hecho para: X ★"; tocándolo se ve la reseña completa.
- **Comprobante obligatorio:** para avisar que transfirió, el cliente tiene que subir la captura o el PDF del comprobante. Queda guardado en un archivo privado (solo lo ven el cliente y el admin) y en el panel aparece "Ver comprobante" en cada reserva.
- **Dirección privada (hecho el 11/12):** el cliente carga calle, piso/depto, entre calles e indicaciones al publicar o al reservar. El profesional solo ve el barrio hasta que la reserva está paga; ahí la dirección aparece en el panel y como tarjeta en el chat, con botón a Google Maps. Lo controla la base de datos, no solo la pantalla.
- **Lectura del chat con reglas (hecho el 11/12):** se anotan los montos ("95 mil", "95k", "95 lucas", "$95.000", "lo dejo en 95000") y las fechas ("mañana", "el jueves", "11/12") que se mencionan. Al reservar: si el monto es menor a lo último que hablaron o la fecha no coincide, el cliente ve un aviso y tiene que confirmar; si igual queda distinto, aparece un "Ojo" en el chat para los dos y a vos te llega "Posible precio rebajado" con link al chat. En el panel, cada reserva tiene "Ver chat" (solo lectura para el admin).
- En el panel de admin: aviso "el cliente subió el comprobante" en las reservas por cobrar, y los datos de cobro (alias, titular, CBU) se editan desde ahí.

## 7. Cómo evitar que arreglen por afuera

No se puede evitar al 100 %. Airbnb tampoco lo logra. La estrategia es doble: **dificultarlo** y sobre todo **que convenga quedarse en la app**.

### Barreras (dificultarlo)
- **Datos de contacto ocultos:** ni el teléfono ni el email se muestran nunca. El chat es interno.
- **Detector en el chat:** bloquea o tapa teléfonos, emails, CBU/CVU, alias, links de WhatsApp e Instagram, incluso escritos raro ("once cinco cuatro…", "mi ig es…"). Se hace con reglas más un filtro con IA.
- **Notas de voz transcritas automáticamente** y pasadas por el mismo filtro.
- **Fotos revisadas:** que no tengan un número escrito en un cartel o una tarjeta.
- **Sistema de avisos:** 1.º advertencia, 2.º baja en el ranking, 3.º suspensión.
- **Llamadas con número enmascarado** (fase posterior): si necesitan hablar, llaman desde la app sin ver el número real.

### Incentivos (que convenga quedarse)
**Para el cliente:**
- 🛡️ **Pago protegido:** si el trabajo sale mal, no pierde la plata.
- 🔧 **Garantía de 30 días** en trabajos pagados por la app: si vuelve a fallar, el trabajador vuelve sin cargo, o hay mediación.
- Historial de trabajos, facturas y recordatorios de mantenimiento.
- (A futuro) **seguro** por daños durante el trabajo.

**Para el trabajador:**
- ⭐ **Solo los trabajos por la app suman reseñas, estrellas e insignias.** Su reputación, que es lo que le trae clientes, solo crece adentro.
- 📈 Mejor posición en las búsquedas cuantos más trabajos completa en la app.
- 💰 **Cobro asegurado:** no le pasa más que no le paguen o que le "cuelguen" el saldo.
- Presupuestos en PDF, agenda y clientes recurrentes automáticos.

---

## 8. Reseñas

- Solo las puede dejar el cliente que **pagó un trabajo por la app**.
- Puntaje por **puntualidad, limpieza, precio y calidad**, más un comentario y fotos.
- El trabajador también califica al cliente, para tener un registro de clientes problemáticos.
- El trabajador puede **responder** una reseña públicamente.
- No se pueden borrar. Solo el admin puede quitarlas por motivos claros (insultos, falsas).

---

## 9. Funciones extra (ordenadas por valor y esfuerzo)

| Función | Valor | Esfuerzo | Cuándo |
|---|---|---|---|
| **Reputación portable** (link + QR del perfil para la camioneta y las tarjetas) | Alto: trae clientes nuevos a la app | Bajo | Lanzamiento |
| **Presupuestos en PDF** con plantilla | Alto para el trabajador | Bajo | Lanzamiento |
| **Modo urgente** 🚨 | Muy alto, diferencial | Alto | Febrero |
| **Agenda y recordatorios** ("service del aire cada 6 meses", "pileta semanal") | Alto: genera recurrencia | Medio | Febrero |
| **Diagnóstico con IA** (foto o código de error → posible falla + qué técnico buscar) | Medio-alto, "efecto wow" | Medio | Marzo |

---

## 10. Cómo gana plata

1. **Comisión con pago protegido**: el ingreso principal (ver sección 6).
2. **Plan Pro muy económico** para trabajadores, del orden de **USD 3–5 por mes en pesos**, ajustado por inflación:
   - Aparece más arriba en búsquedas y en el feed.
   - Postulaciones ilimitadas (el plan gratis tiene, por ejemplo, 10 por mes).
   - Estadísticas (visitas al perfil, tasa de conversión).
   - Insignia "Pro".
   - Comisión un poco más baja.
3. **Publicidad segmentada**: ferreterías y corralones de la zona, casas de repuestos, marcas de herramientas, distribuidores de cloro y productos de pileta.
4. **Alianzas**: descuentos en materiales para trabajadores verificados (le sirve al trabajador y atrae comercios).

### ¿Y las descargas de las tiendas?
- En la práctica, **las descargas no generan ingresos**: Google Play y App Store no pagan por descarga. Solo cobrás si la app es **paga**.
- **No conviene que sea paga:** una red social necesita muchos usuarios, y una app paga frena las descargas, sobre todo del lado de los clientes. La app es **gratis** y la plata viene de comisiones, plan Pro y publicidad.
- **Ojo con el plan Pro dentro de la app:**
  - Apple exige que las **suscripciones digitales** compradas dentro de la app de iPhone se cobren con su sistema (In-App Purchase). Apple se queda con un 15 % (programa para pequeñas empresas) o un 30 %. Google Play tiene una regla parecida.
  - Opciones: cobrar el Pro con In-App Purchase y absorber ese costo, o venderlo **desde la web** con Mercado Pago, según lo que permitan las reglas vigentes de cada tienda en Argentina.
  - Hay que revisar esto antes de lanzar el Pro (febrero).
- **Los pagos de los trabajos NO pagan comisión a las tiendas:** son servicios físicos, como en Uber, Rappi o Airbnb. Se cobran con Mercado Pago sin problema.
- **Costos de publicar:** Google Play cobra USD 25 una sola vez; Apple cobra USD 99 por año.

---

## 11. Tecnología

| Parte | Elección |
|---|---|
| **Lanzamiento: app web instalable (PWA)** | HTML + JS liviano en `app/`, publicado en GitHub Pages. Se instala desde el navegador en la pantalla de inicio (Android: botón "Instalar"; iPhone: Compartir → Agregar a inicio). Se actualiza al instante, sin pasar por revisión de tiendas, y sirve para probar en el barrio en semanas |
| Después: **Google Play y App Store** | Si la prueba funciona, se empaqueta la misma app: Android con TWA (Bubblewrap/PWABuilder) para Play Store; iOS con Capacitor (Apple pide algo más que una web envuelta: push, cámara, etc.). Si hiciera falta más rendimiento nativo, se evalúa React Native + Expo |
| Backend, base de datos, autenticación, archivos, chat en tiempo real | **Supabase** (Postgres + PostGIS para distancias) |
| Login | Teléfono con código por SMS/WhatsApp + Google (+ "Iniciar sesión con Apple", que es obligatorio en iOS si se ofrece login social) |
| Verificación de identidad | Lanzamiento: DNI + selfie con aprobación manual. Después: proveedor con validación RENAPER y prueba de vida |
| Pagos de trabajos | Mercado Pago Marketplace (a confirmar) |
| Plan Pro | In-App Purchase (iOS/Android) o web, según las reglas de cada tienda |
| Notificaciones | Web Push (Android y iPhone con la app instalada, iOS 16.4+); en las tiendas, push nativo |
| Mapas | Google Maps |
| Filtro del chat e IA de diagnóstico | Reglas + modelo de IA vía API |
| Perfiles públicos (para Google y para los QR) | Las mismas páginas de la app web |
| Panel de admin | Pantallas de admin dentro de la app web (rol `admin`) |

---

## 12. Plan intensivo: lanzamiento ~15 de enero de 2027 (6 semanas)

**Recortes para llegar a la fecha:**
- **Primero sale como app web instalable (PWA)**: rápida de sacar, se actualiza al instante y se prueba con gente real en el barrio sin esperar revisiones de las tiendas.
- **Después, si funciona, se empaqueta para Google Play** (más rápido de aprobar) **y App Store** (su revisión puede tardar y pedir cambios). Las cuentas de desarrollador se pueden ir abriendo antes.
- **Verificación en el lanzamiento:** DNI frente y dorso + selfie con prueba de vida subidos en la app, con **aprobación manual en el panel de admin**. La validación automática contra RENAPER se conecta cuando esté la cuenta del proveedor, sin frenar el lanzamiento.
- **Disputas y garantía:** se resuelven a mano desde el admin.
- **Para después del lanzamiento:** modo urgente, recordatorios, plan Pro e IA.

| Semana | Fechas | Entregable |
|---|---|---|
| 1 | 5–11 dic | **Landing + registro de trabajadores online** y salida a buscarlos (meta 100+ para el lanzamiento). Supabase + app web instalable (PWA) + esquema base. Abrir cuentas: **Google Play Console, Apple Developer** (la cuenta de Apple puede tardar días en aprobarse), Mercado Pago Developers/Marketplace. Turno con contador o abogado. |
| 2 | 12–18 dic | Login con teléfono, perfiles de cliente y de trabajador, oficios y zonas, **portafolio**, **verificación DNI + selfie** y panel de admin para aprobar. |
| 3 | 19–25 dic | **Feed social** de trabajadores (posts, likes, comentarios, seguir), **búsqueda con filtros**, **publicar trabajo**, feed de trabajos y **postulaciones con presupuesto inicial**. |
| 4 | 26 dic–1 ene | **Chat** (texto, fotos, audio) con **filtro anti-contacto**, notificaciones push, **reseñas** (4 criterios, en las dos direcciones). |
| 5 | 2–8 ene | **Pago protegido** con Mercado Pago (reserva 15 % = 7 % comisión + 8 % adelanto, retención, liberación a las 72 h, anticipo de materiales), presupuesto en PDF, **link/QR del perfil**. **Envío a prueba cerrada de Google Play y a TestFlight/revisión de Apple.** |
| 6 | 9–15 ene | **Beta con 20–30 trabajadores y clientes reales**, arreglos, términos y condiciones + política de privacidad (las dos tiendas las exigen), publicación. 🚀 **Lanzamiento ~15/1.** |
| Post | feb | 🚨 Modo urgente, recordatorios (aire y pileta), plan Pro. |
| Post | mar+ | IA de diagnóstico, comunidad por oficio, oficios de otoño, anunciantes, llamadas enmascaradas, expansión a otras zonas. |

**Riesgos del plan corto:**
- La aprobación de Mercado Pago Marketplace, Apple y Google puede demorar. Por eso se piden en la semana 1.
- Las fiestas caen en el medio.

**Plan B:** si Mercado Pago no está listo el 15/1, se lanza con contratación + chat + reseñas, y el pago protegido (con la comisión) se activa apenas esté.

---

## 13. Métricas para seguir

- Trabajadores verificados por oficio y zona.
- Publicaciones de trabajo → % que recibe postulaciones → % que se contrata.
- Tiempo hasta la primera postulación (meta: menos de 1 h).
- Trabajos pagados por mes y **monto total transaccionado**.
- % de chats con intentos de pasar el contacto (indica cuánta fuga hay).
- Clientes que vuelven a contratar.
- Disputas sobre trabajos (meta: menos del 3 %).

---

## 14. Riesgos y cómo cubrirlos

| Riesgo | Mitigación |
|---|---|
| App vacía al lanzar | Semana 1–6: salir a sumar trabajadores desde ya, antes de abrir a clientes |
| Arreglan por afuera | Sección 7: barreras + incentivos (garantía, reputación solo adentro) |
| Legal y pagos (retención de fondos) | Usar un procesador habilitado y asesorarse antes de cobrar |
| Un trabajador causa un problema grave en una casa | Verificación fuerte, antecedentes, reseñas, suspensión, seguro a futuro |
| Inflación (precios y plan Pro) | Precios en pesos ajustables, plan Pro atado a un valor de referencia |
| Estacionalidad (aire y pileta solo en verano) | Sumar oficios de invierno después del lanzamiento y aprovechar el mantenimiento recurrente |

---

## 15. Próximos pasos inmediatos (esta semana)

1. ✅ Repositorio creado: `solucion-ya`.
2. ✅ Nombre: **Solución Ya**.
3. Crear el proyecto en Supabase y cargar las migraciones de `supabase/migrations/`.
4. Publicar la **landing de registro de trabajadores** (`landing/`) y salir a buscar los primeros.
5. Abrir las cuentas de Google Play Console, Apple Developer y Mercado Pago Developers.
6. Turno con un contador o abogado: comisión, facturación, IVA, términos y condiciones, datos personales. **Ver el checklist antes de lanzar (sección 21).**

---

## 16. Cómo atraer a los trabajadores

Sin trabajadores no hay clientes. Esta es la tarea número 1 de las semanas 1 a 6 y se hace **antes** de salir a buscar clientes. Meta: **100+ verificados para el 15/1**, con al menos 20 por oficio de lanzamiento.

### La propuesta para el trabajador (el mensaje)
> "Más trabajos en tu zona, cobro asegurado y tu reputación en un solo lugar. Gratis."

- **Clientes nuevos sin pagar publicidad:** le llegan trabajos de su zona y de su oficio.
- **Cobro asegurado:** la plata ya está depositada antes de que vaya; se terminó el "te pago la semana que viene".
- **Su vidriera profesional:** perfil con fotos de antes y después, estrellas e insignia de verificado. Su link y su QR reemplazan la tarjeta.
- **Presupuestos en PDF** en 30 segundos, que lo hacen ver más profesional.
- **Gratis para empezar:** sin cuota y con la comisión más baja del mercado.

### Beneficios de lanzamiento ("Fundadores")
- **Insignia "Fundador"** para siempre en el perfil de los primeros 100.
- **0 % de comisión en los primeros 3 trabajos** (en esos trabajos el profesional se queda con toda la reserva). Decidido el 10/12: por cantidad de trabajos, no por meses.
- **Plan Pro gratis durante 6 meses** cuando salga.
- **Mejor posición en las búsquedas** durante el lanzamiento.
- **Referidos:** por cada colega que trae y que se verifica, 1 mes más sin comisión.

### Dónde encontrarlos (CABA y Zona Norte)
1. **Ferreterías, corralones y casas de repuestos:** de aire acondicionado y refrigeración, productos de pileta, electricidad y sanitarios. Ahí compran todos los días.
   - Dejar un **cartel con QR** en el mostrador ("¿Sos técnico? Sumate gratis").
   - Hacer un acuerdo con el dueño: le damos visibilidad como "comercio amigo" en la app.
2. **Grupos de Facebook y WhatsApp:** de oficios ("Técnicos de aire acondicionado Argentina", "Electricistas matriculados") y de barrios de ZN, donde los vecinos piden recomendaciones.
3. **Marketplace, Google Maps, Instagram y avisos clasificados:** contactar uno por uno a quienes ya ofrecen sus servicios.
4. **Puerta a puerta digital:** escribirle por WhatsApp a quienes tienen carteles en la calle, en camionetas o en volantes.
5. **Escuelas y cursos técnicos:** de refrigeración, electricidad y gas. Egresados nuevos que buscan clientes.
6. **Proveedores de cloro y productos de pileta de ZN:** conocen a todos los pileteros.
7. **Referidos de los primeros:** cada trabajador conoce a 5 colegas.

### Cómo sumarlos sin fricción
- **La landing pide solo 4 datos:** nombre, WhatsApp, oficio y zona. Toma 30 segundos.
- **Seguimiento por WhatsApp en menos de 24 h:** un mensaje humano, un audio corto explicando, y ayuda para armar el perfil.
- **Alta asistida:** el día del lanzamiento, nosotros les armamos el perfil con sus fotos si lo prefieren.
- **Verificación simple:** foto del DNI y una selfie desde el celular, explicadas con un video de 30 segundos.

### Contenido para atraerlos
- Videos cortos en TikTok e Instagram: "Cuánto gana un técnico de aire en verano", "Cómo armar un presupuesto profesional", "Cobrá seguro".
- Testimonios de los primeros trabajadores apenas tengan trabajos.

### Métricas de captación
- Registros por día en la landing y de qué canal vienen.
- % de registrados que completan la verificación (meta: más del 60 %).
- Trabajadores verificados por oficio y por zona.
- Tiempo desde el registro hasta el primer trabajo.

---

## 17. Competencia (relevamiento de diciembre 2026)

| Plataforma | Qué es | Modelo de cobro | Estado |
|---|---|---|---|
| **Clickie** (Córdoba) | "Uber de oficios" con IA. Técnicos verificados por la empresa y pago dentro de la app | **15 % al profesional + 5–10 % al usuario**. Clickie Pro a USD 15 por mes baja la comisión al 12 % | **Competidor principal.** Ya opera en CABA, GBA, La Plata, Rosario y Mar del Plata. Más de 1.000 profesionales y una ronda ángel de USD 150.000 |
| **Servidos** | Clasificados de servicios con contacto directo por WhatsApp | Sin comisión | Sin pago protegido ni verificación fuerte |
| **Hokeear** | Servicios del hogar en Buenos Aires | Precio cerrado + pago seguro | Hay que relevarlo más |
| **Hogarex, Muovi, Tegu, Yamba, OficiosApp** | Apps nuevas de profesionales verificados | Varía | Chicas o en lanzamiento |
| **Resolvé Ya** | Urgencias del hogar | Monto fijo, sin porcentaje | — |
| **HomeSolution** | Directorio clásico | Pago por contacto (lead) | En declive |
| **IguanaFix** | Fue el líder | Comisión alta | Prácticamente inactivo. Se dice que la comisión espantó a los profesionales |
| **Zolvers** | Servicio doméstico (limpieza, niñeras) | — | Otro foco |
| **Mercado Libre Clasificados** | Avisos de servicios | Por aviso | Sin reputación por trabajo ni pago protegido |

### Lo que aprendemos
- **La comisión importa:** IguanaFix se cayó en parte por cobrar mucho. Clickie le cobra 15 % al trabajador; nosotros **7 %**, menos de la mitad. Es el **argumento número 1 para atraer trabajadores**: "Clickie te cobra 15 %, nosotros 7 % (y 0 % en tus primeros 3 trabajos si sos fundador)".
- **Nadie es una red social:** las apps son "pedí y listo". Ninguna tiene feed con antes y después, seguidores ni publicaciones del trabajador. Ese es nuestro **diferencial de marca**: la vidriera del trabajador.
- **Foco de nicho:** ninguna apunta específicamente a **pileteros + aire acondicionado + Zona Norte en verano**. Hay que entrar fuerte ahí en vez de competir de frente en "todos los oficios, todo el país".
- **Lo que ya ofrece la competencia y es obligatorio igualar:** verificación de identidad, pago dentro de la app, reseñas y precio antes de elegir.
- **Diferenciales a sostener:** modo urgente, presupuestos en PDF, recordatorios de mantenimiento, link/QR del perfil y filtro anti-contacto.

### Riesgos
- Clickie tiene inversión y ventaja de tiempo, y puede bajar su comisión si crecemos. Defensa: comunidad y reputación de los trabajadores dentro de la app, nicho de Zona Norte y costo bajo.

Fuentes: [iProfesional sobre Clickie](https://www.iprofesional.com/negocios/464543-clickie-app-de-plomeros-y-electricistas-que-se-expande-en-argentina), [Forbes Argentina sobre Clickie](https://www.forbesargentina.com/negocios/el-momento-uber-oficios-startup-cordobesa-usa-inteligencia-artificial-ordenar-negocio-arreglos-hogar-n92074), [Mercado: ronda de Clickie](https://mercado.com.ar/negocios/clickie-cerro-una-ronda-angel-por-us-150-000-y-proyecta-expansion-regional), [Servidos](https://servidos.ar/nosotros), [Hokeear](https://www.hokeear.com/), [Hogarex](https://app.hogarex.ar/), [iProfesional sobre Resolvé Ya](https://www.iprofesional.com/tecnologia/328594-resolve-ya-la-app-que-soluciona-necesidades-urgentes-en-el-hogar), [Qué pasó con IguanaFix](https://todoresuelto.com/blog/alternativa-a-iguanafix), [Marketplaces de servicios en Argentina](https://solvitapp.com.ar/blog/como-elegir-marketplace-servicios-hogar).

---

## 18. Cobros sin Mercado Pago: billetera interna (decidido el 10/12)

Mercado Pago queda para el final (y puede que no se haga). Mientras tanto, **la reserva entra a la cuenta de Solución Ya** y vos se la pasás al profesional:

1. El cliente reserva y transfiere la reserva (15 %, o la visita completa) al alias/CBU de Solución Ya.
2. Desde el **panel de admin** confirmás que llegó la transferencia → la reserva queda "pagada" y al profesional le llega el aviso.
3. Cuando el trabajo se completa (o se cancela), el sistema acredita lo que le corresponde en la **billetera interna** del profesional (adelanto del 8 %, o la reserva si el cliente canceló tarde).
4. El profesional pide un **retiro** desde la app → te llega a vos (aviso + mail) → transferís → lo marcás como pagado.

**Sistema interno de admin** (todo en el panel):
- Pagos de reservas por confirmar.
- **Solicitudes de retiro** (aprobar, marcar transferido, rechazar con motivo).
- **Reclamos** (cliente o profesional): ver chat y fotos, resolver (devolver, liberar, penalizar).
- Verificaciones de identidad (DNI + selfie) por aprobar.
- Avisos para mandar por WhatsApp.
- **Mail para vos** cada vez que pasa algo importante: nuevo trabajo reservado, nuevo pago para confirmar, nuevo reclamo, nueva solicitud de retiro, nueva verificación. (Necesita un servicio de envío de mails, por ejemplo Resend, con el mail del proyecto.)

**Reglas de retiro (hechas):** mínimo $10.000 · se pagan en 48 horas hábiles · la cuenta tiene que estar a nombre de la persona del DNI verificado (el panel avisa si no coincide) · solo entra plata ganada por trabajos, no se puede cargar dinero · un retiro en curso a la vez.

**Mails para vos (hechos, falta la clave de Resend):** nueva reserva (con servicio, fecha, cliente y profesional con teléfonos, presupuesto y reserva), trabajo completado, reclamo o "no se presentó", cancelación con lo que hay que devolver, trabajo pagado que pasó 24 h de su fecha sin confirmar, profesional nuevo, verificación para aprobar y solicitud de retiro.

**Panel de admin (hecho):** Reservas (avisar por WhatsApp con mensaje armado + "Avisado ✓", confirmar pagos, reclamos, devoluciones, pedidos directos), Verificaciones (fotos + nombre del DNI), Retiros, Profesionales (saldo, movimientos, ajustes con motivo, editar o borrar reseñas) y Avisos (historial).

## 18 b. Que al profesional le convenga seguir por la app

- **"N trabajos verificados"** en el perfil: solo suben con trabajos reservados por la app. *(hecho)*
- **"N clientes lo volvieron a contratar"**: solo cuenta si la recontratación pasa por la app. *(hecho)*
- **Niveles** Nuevo → Confiable (5 trabajos, 3 reseñas, 4,3) → Destacado (25, 10, 4,6) → Top (75, 30, 4,8). *(hecho; falta usarlos para ordenar el feed y las búsquedas)*
- **Las reseñas viejas pesan menos:** una de hace un año pesa la mitad; sumar trabajos de los últimos 60 días también suma. *(puntaje hecho, falta ordenar con él)*
- **Comisión 5 % cuando el cliente repite** con el mismo profesional (7 % la primera vez, 0 % fundadores). *(hecho)*
- **Botón "Volver a contratar"** en el historial del cliente: arma el pedido directo al mismo profesional con un toque. *(hecho: en el chat y en los favoritos de Mensajes)*

## 19. Mantenimiento recurrente (planes fijos)

Hay oficios donde el trabajo se repite:
- **Piletero:** limpieza y químicos cada 7 o 15 días, de noviembre a marzo.
- **Jardinero:** corte de pasto cada 15 días.
- **Aire acondicionado:** limpieza de filtros antes del verano y antes del invierno.
- **Fumigación:** cada 3 o 6 meses.

En vez de publicar un pedido cada vez, el cliente contrata un **plan**: "Mantenimiento de pileta, cada 15 días, de diciembre a marzo, $X por visita".

Cómo funciona:
1. El profesional **ofrece el plan** con frecuencia y precio por visita. **Aparece en su perfil** como "Plan fijo" para contratar.
2. El cliente se suscribe. Sin Mercado Pago: paga la reserva de cada mes por transferencia (como el resto); con Mercado Pago, sería débito automático mensual.
3. Solución Ya cobra la comisión **todos los meses**, no una sola vez.
4. La app le recuerda al profesional "mañana tenés la pileta de Juan", y el cliente confirma cada visita.

Por qué importa: resuelve el riesgo de que arreglen por afuera (al cliente le resulta cómodo y al profesional le da **ingreso fijo**, que es lo que más valora). Es un muy buen argumento para sumar profesionales.

## 20. Insignias del perfil (para motivar a los profesionales)

Se ganan solas con el uso de la app y se muestran en el perfil y en las publicaciones:
- **Identidad verificada** (anillo naranja en la foto).
- **Fundador** (de los primeros en sumarse).
- **Trabajos por la app:** 5, 25, 100.
- **Reseñas:** 10, 50.
- **Muy bien calificado:** promedio 4,8 o más con al menos 5 reseñas.
- **Clientes fijos:** 3 o más clientes que lo contrataron más de una vez.
- **Plan fijo:** ofrece mantenimiento recurrente.
- Próximas: "Responde rápido", "Cero cancelaciones", "Con matrícula".

## 21. Checklist antes de lanzar (recordatorio)

> **⚠️ RECORDATORIO ANTES DE PUBLICAR:** existen los borradores de **términos y condiciones** y **política de privacidad** en `docs/legal/` (`terminos-y-condiciones-BORRADOR.md` y `politica-de-privacidad-BORRADOR.md`). Se van actualizando cada vez que aparece un bache nuevo. **Hay que pasarlos a un abogado, completar los [CORCHETES] y reemplazar el texto provisorio del registro antes de publicar.**
> Antes de cada cambio grande y antes de publicar, correr las **pruebas del circuito de la plata**: `supabase/tests/circuito_plata.sql` (tienen que dar 0 FALLAS).

- [ ] **Impuestos:** vas a facturar comisiones. Hablar con un contador sobre la categoría fiscal (**monotributo o responsable inscripto**), cómo facturar la comisión, IVA y qué pasa con la plata de las reservas que pasa por tu cuenta.
- [ ] Términos y condiciones y política de privacidad definitivos (Ley 25.326). Tienen que decir que **los chats se revisan automáticamente** (montos, fechas y datos de contacto) por seguridad y para evitar fraudes, y que **la garantía y la devolución cubren solo lo reservado por la app**.
- [ ] Supabase: URL del sitio configurada, servicio de mails propio (SMTP). **Plan:** arrancar en el gratis (costo casi 0). Con uso diario no se pausa (se pausa tras 7 días sin actividad). Lo que no tiene es copia de seguridad diaria: armar una copia automática gratis antes de lanzar y pasar al plan pago (USD 25/mes) cuando entre plata de forma regular o cuando el almacenamiento (1 GB de archivos, 500 MB de base) se acerque al límite.
- [ ] Decidir si el repo pasa a privado (GitHub Pages con repo privado requiere GitHub Pro; alternativa gratis: Netlify).
- [ ] Alias/CBU de Solución Ya para recibir reservas.
- [ ] Servicio de mails para los avisos (Resend u otro).
- [ ] Cuentas de Google Play y Apple Developer (si se empaqueta para las tiendas).
- [ ] Probar el flujo completo con 5–10 profesionales reales.

### Ticket en el chat, aviso inicial y bloqueo de "arreglar por fuera" (dic 2026)
- **Ticket del trabajo** arriba del chat: se arma solo con lo que leen las reglas (último monto y día/hora hablados). Muestra el precio, el día, el lugar (con candado), la reserva y lo que se paga en mano, junto con el botón "Reservar con estos datos". Arranca cerrado en una línea (precio · día); se abre tocándolo (el botón de reservar está adentro) y se cierra con la barra "Cerrar ticket" de abajo. El modal de reserva viene prellenado con esos datos.
- **Aviso al inicio del chat**: al cliente le pide qué pasa, marca/modelo, fotos o video, qué espera al final y cómo es el acceso, y le aclara que si algo no quedó escrito no se puede reclamar. Al trabajador le pide que pregunte todo antes de cotizar.
- **Dirección**: el formulario aclara que por seguridad no se comparte hasta la reserva.
- **Bloqueo por palabras clave** (`private.offplatform_reason`): datos de contacto (WhatsApp, IG, cualquier "@", "pasame tu número", "llamame"...) y arreglos por fuera ("sin la app", "por afuera", "cancelá y te lo hago", "más barato si me transferís"...). Cualquier mención de "comisión" también se bloquea. El mensaje se reemplaza por un aviso, el original queda en `chat_flags` (solo lo ve el admin) y se genera un aviso al admin, como máximo uno cada 6 h por conversación, con el conteo de reincidencia.

### Decisiones de diciembre 2026 (revisión del otro chat)
- **Precio confirmado por el profesional:** después de que el cliente reserva, el profesional responde "¿el precio es correcto?". Si dice que no y no está pago, la reserva se cancela sola y se le pide al cliente que reserve con el precio correcto; si ya estaba paga, se avisa al admin. El admin ve en cada reserva si el precio está confirmado.
- **Comprobantes:** el panel avisa que un comprobante se puede falsificar y pide confirmar que la plata llegó a la cuenta antes de marcar pagado.
- **Fotos de DNI y selfie: NO se borran.** Se guardan por posibles delitos o reclamos (decisión del dueño). Queda reflejado en la política de privacidad; el plazo lo define el abogado.
- **Propuestas ordenadas por calificación:** en Mensajes, el cliente ve las propuestas agrupadas por pedido y ordenadas por puntaje (nivel + reseñas recientes), con estrellas, cantidad de reseñas, trabajos y nivel al costado de cada una.
- **Panel de métricas** en el admin (pestaña Métricas): pedidos, % que reciben postulación, tiempo hasta la primera postulación, % que termina en reserva, plata movida, comisión, cancelaciones, clientes y profesionales nuevos, mensajes bloqueados. Últimos 7, 30 o 90 días.
- **Servicios fijos y planes de mantenimiento (hecho):** el profesional crea servicios con precio fijo y frecuencia (una vez, semanal, cada 15 días, mensual). Se le pregunta al registrarse (paso "Trabajo fijo", con ideas según su oficio) y puede crear más desde su perfil. El cliente toca "Pedir este servicio" y se abre el chat con el precio ya puesto. Al terminar un plan, el chat ofrece "Pedir el próximo" con el mismo precio. Pendiente: recordatorios automáticos de la próxima visita.
- **Pruebas automáticas del circuito de la plata:** `supabase/tests/circuito_plata.sql` (22 controles: reserva 15 %, comisión 7 %, cliente que repite 5 %, fundador 0 %, pago, liberación a la billetera, cada tipo de cancelación, confirmación de precio, retiros y permisos).
- **Pendientes para después del lanzamiento:** notificaciones push (funcionan en la web instalada, Android y iPhone), perfiles públicos que aparezcan en Google, botón "Disponible ahora" (primer paso del modo urgente).

## 22. Marca, comisiones, plan Pro y metas (decidido el 11/12/2026)

### Marca
- Logo: "solución" en cursiva + "YA" en mayúsculas. Eslogan: **"Viví de tu oficio"**. Colores: naranja `#FF5A1F` y azul oscuro `#14202E`.
- Encabezado de la app: `app/brand/solucion-ya-isologo-horizontal-color.svg` (en fondo oscuro, la versión `-negativo`). Login y landing: versión con eslogan.
- Íconos de la app instalable en `app/icons/` (favicon.ico y favicon.svg con el "YA" mini, icon-192, icon-512, maskable-512, apple-touch-icon-180).
- Kit completo (todas las variantes SVG, fuentes Kaushan Script y Outfit con su licencia OFL, íconos de tiendas y adaptativos de Android) en `assets/marca/`. Los logos ya traen las letras convertidas en trazos, así que por ahora no hace falta cargar Kaushan en la web.

### Comisión al profesional (sale de la seña)
| Caso | Comisión |
|---|---|
| Fundador, primeros 3 trabajos | 0 % |
| Cliente nuevo | 7 % |
| Cliente que repite con el mismo profesional | 5 % |
| Cliente que repite y el profesional es Pro | **3,5 %** |
- Se calcula en la base (`prepare_booking`), nunca en la app. Cada reserva guarda **el motivo** de la tasa que se le aplicó.

### Plan Pro
- Precio **$9.900 por mes**. Lanzamiento: **$4.900 los primeros 3 meses**. **Fundadores: 6 meses gratis.** Todo configurable en `settings`.
- Se paga por transferencia con **comprobante obligatorio**; lo activa el admin. Vence por mes y avisa antes del vencimiento. Se vende desde la web, no dentro de las apps de las tiendas.
- Beneficios: recuadro destacado con 🔥 y etiqueta "Pro" (feed, propuestas y perfil); sube en el orden **solo con buena reputación** (promedio ≥ 4,3, o "Nuevo" sin reseñas negativas); 3,5 % con clientes que repiten; postulaciones ilimitadas (el plan gratis tiene un tope mensual configurable, por ejemplo 10); estadísticas de visitas al perfil, postulaciones enviadas y cuántas se convirtieron en reservas.
- El orden del feed y de las propuestas combina nivel + puntaje de reputación + zona + Pro.

### Metas y premios
- Los premios entran a la billetera como movimiento `premio`, **pendientes** hasta 7 días sin reclamos; después quedan disponibles.
- **Cargo por retiro: $600** (`withdrawal_fee`). Se muestra antes de confirmar y queda como movimiento de la billetera.
- Para que un trabajo cuente: monto mínimo **$80.000** (configurable), clientes distintos con DNI verificado que no compartan dirección, teléfono ni dispositivo con el profesional, trabajo terminado y reseñado, 7 días sin reclamos. Los trabajos de fundador al 0 % no cuentan. Máximo un premio de cada tipo por mes. Presupuesto mensual: 15–20 % de la comisión cobrada, con alerta por mail al admin cuando se acerca al límite.
- Metas: 5 trabajos con clientes nuevos en el mes → $10.000; 5 recontrataciones en 90 días → **$10.000**; desafío de verano, 20 trabajos de diciembre a febrero → **$25.000**. Son los valores de arranque: quedan en `settings` para ajustarlos después.
- "Traé a tus clientes": link y código (por ejemplo SY-CARLOS23). Cuando el cliente invitado termina su primer trabajo con ese profesional, el profesional gana 1 trabajo sin comisión. Se cuenta cuántos clientes trae cada uno.
- Invitar colegas: 1 mes sin comisión cuando el colega se verifica y termina su primer trabajo.
- Logros sin plata: perfil completo (3 días destacado), primer trabajo, primera reseña 5★, "Cero cancelaciones", "Responde rápido", ranking mensual por oficio y zona, más visibilidad por subir 4 trabajos de antes y después. Pantalla "Mis metas".

### Implementado (11/12)
- Comisión 3,5 % (Pro con cliente que repite), trabajos sin comisión ganados (`bonus_free_jobs`) y mes sin comisión (`fee_free_until`): en `prepare_booking`; cada reserva guarda `fee_reason` y `fee_rate`.
- Cargo por retiro de $600: el profesional elige cuánto sacar del saldo y le transferimos eso menos $600. Queda como movimiento `withdrawal_fee`; si el retiro se rechaza, vuelve todo.
- Billetera con saldo **disponible** y **pendiente** (`available_at`), lista para los premios.
- Tests: `supabase/tests/circuito_plata.sql`, 38 chequeos OK.
- Falta: alta de Pro con comprobante, tope de postulaciones, orden del feed, metas y premios automáticos, códigos de invitación.

### Regla de oro
Todo lo que mueve plata (premios, cargo por retiro, 3,5 %, Pro, trabajos sin comisión) **se calcula en la base de datos** y queda como **movimientos de la billetera**. Nadie edita saldos a mano: las correcciones también son movimientos.

### Pendiente de definir (ver respuesta del 11/12)
- ~~Tope del 50 % por premio~~: descartado (11/12). Con mínimo $80.000 todas las metas dejan ganancia: clientes nuevos te quedan $18.000, recontrataciones $10.000 (con Pro, $4.000), verano ~$71.000.
- Borrar las fotos de DNI a los 30 días contradice la decisión de **guardar todo**: por ahora se guardan.
- Plan pago de Supabase: se posterga mientras se pueda (arranque con costo casi 0).
