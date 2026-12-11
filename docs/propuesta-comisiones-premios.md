# Propuesta: comisiones, premios e incentivos (BORRADOR para revisar)

> Armado el 11/12/2026 a partir de la idea del dueño: reserva del 20 % (10 % comisión + 10 % adelanto),
> comisión inicial del 10 % y premios mixtos (plata + trabajos con menos comisión).
> **No está implementado.** Hoy rige lo de la sección 22 del PLAN (7 % / 5 % / 3,5 %). Ticket de referencia: $80.000.

## 1. La base

| | Hoy | Propuesta |
|---|---|---|
| Reserva que paga el cliente por la app | 15 % | **20 %** |
| Comisión con cliente nuevo | 7 % | **10 %** |
| Adelanto que va a la billetera del profesional | 8 % | **10 %** |
| Cliente que repite | 5 % | **7 %** |
| Cliente que repite + Pro | 3,5 % | **5 %** |
| Fundador, primeros 3 trabajos | 0 % | 0 % (se lleva el 20 % entero de adelanto) |

En un trabajo de $80.000: el cliente reserva $16.000; vos te quedás $8.000 y al profesional le van $8.000 a la billetera. El resto ($64.000) lo paga en mano.

Por qué mantener el descuento por cliente que repite: es lo que hace que no se lleven al cliente por fuera de la app.

## 2. Idea clave: premios en comisión vs. premios en plata

- **Bajar la comisión de los próximos trabajos** te cuesta plata solo si el profesional sigue trabajando por la app. Si no trabaja, no te cuesta nada. Se paga solo.
- **Premio en plata** lo pagás sí o sí, es más llamativo y sirve para el anuncio ("ganate $10.000").

Por eso la propuesta mezcla: la escalera de comisión hace el trabajo de fondo y la plata se usa en pocos premios grandes.

## 3. Escalera del mes (se reinicia el día 1)

| Meta en el mes | Premio | Cuánto te cuesta (trabajos de $80.000) |
|---|---|---|
| 5 trabajos terminados | Los **próximos 5 trabajos al 7 %** (en vez de 10 %) | Hasta $12.000, solo si hace esos 5 trabajos |
| 10 trabajos terminados | **$10.000 en plata** + los próximos 2 trabajos al 7 % | $10.000 + $4.800 |

Las metas de siempre, que no se reinician:

| Meta | Premio | Lo que te dejan esos trabajos | Te queda |
|---|---|---|---|
| 5 recontrataciones en 90 días | $10.000 | 5 × $5.600 (7 %) = $28.000 | $18.000 |
| Verano: 20 trabajos de diciembre a febrero | $25.000 | 20 × ~$7.000 = ~$140.000 | ~$115.000 |
| Traer un cliente nuevo a la app | Ese trabajo al 0 % | $0 en ese trabajo, pero ganás un cliente | — |
| Invitar a un colega que se verifica y trabaja | 1 mes al 7 % en vez de 10 % | Solo cuesta si trabaja | — |

Se mantienen las reglas antifraude: monto mínimo $80.000, clientes distintos con DNI verificado, 7 días sin reclamos, los trabajos al 0 % no cuentan para metas, tope de presupuesto mensual para premios en plata.

## 4. Números de un profesional que trabaja mucho

10 trabajos de $80.000 en el mes, todos con clientes nuevos:

| | Comisión |
|---|---|
| Trabajos 1 a 5 al 10 % | $40.000 |
| Trabajos 6 a 10 al 7 % (premio de la meta de 5) | $28.000 |
| Premio en plata por llegar a 10 | −$10.000 |
| **Te queda** | **$58.000** |

Eso es un 7,25 % efectivo. Hoy, con el 7 % fijo, esos mismos 10 trabajos te dejan $56.000 y no hay premios. **Ganás más, y encima tenés premios para promocionar.**

Un profesional que hace 3 trabajos en el mes no llega a ninguna meta: te deja 3 × $8.000 = $24.000 (hoy: $16.800).

## 5. Cosas a tener en cuenta

- **El 20 % de reserva es más plata que el cliente pone por adelantado** ($16.000 en vez de $12.000). Puede frenar a algunos clientes. A favor: el profesional cobra un adelanto más grande y le conviene más la app.
- Con el 10 % seguís por debajo de la competencia (Clickie cobra 15 % al profesional + 5–10 % al usuario).
- Hay que decidir qué pasa con la cancelación con más de 24 h: con el 20 %, devolver "la reserva menos la comisión" es devolver $8.000 de $16.000.
- Los porcentajes, metas y montos quedan en `settings` para ajustarlos sin tocar código.

## 6. A decidir

1. ¿Reserva del 20 % (10 + 10)?
2. ¿Comisión base 10 %, que repite 7 %, que repite con Pro 5 %?
3. ¿Escalera del mes: 5 trabajos → próximos 5 al 7 %; 10 trabajos → $10.000 + próximos 2 al 7 %?
4. ¿Se mantienen recontrataciones ($10.000) y verano ($25.000)?
