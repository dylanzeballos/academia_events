# Comisiones: Beat Dance ↔ academias y Beat Dance ↔ PagosYa

Implementado en `supabase/migrations/20261207150000_platform_commissions.sql`,
`20261208120000_platform_commission_sales_base.sql`,
`supabase/functions/pagosya-api/index.ts` y la app Flutter.

## 1. Modelo (dos flujos separados)

| Flujo | Quién paga | Quién cobra | Base |
|---|---|---|---|
| Comisión Beat Dance | Cada academia | Beat Dance | Ventas confirmadas de la academia: pases de clase, mensuales, VIP y entradas de eventos |
| Comisión PagosYa | Beat Dance (cuenta de la plataforma) | PagosYa | Membresías SaaS + publicación de eventos |

- La comisión de Beat Dance se calcula con un **porcentaje configurable**
  (`payment_platform_config.commission_percent`, 0 % por defecto).
- El período cierra el **domingo a las 00:00 (Bolivia)**. La factura vence el
  **lunes a las 08:00**.
- Cada factura guarda el porcentaje aplicado: cambiarlo no altera facturas ya
  emitidas.
- La comisión de PagosYa **no** se le cobra a la academia por la app: se
  consulta y se paga en la cuenta de la plataforma con el botón
  “Ver y pagar comisión” (acción `platform_commission_session`).

## 2. Tabla `platform_commission_invoices`

Una fila por academia y período (`unique (organization_id, period_start,
currency)`):

- `base_classes` (pases/mensual/VIP), `base_event_sales` (entradas),
  `base_amount`
- `commission_percent`, `amount`
- `status`: `pending` | `overdue` | `paid` | `void`
- `due_at`, `paid_at`, `payment_id`, `intent_id`, `metadata`

RLS: el admin de plataforma ve todo; owner/admin de la academia ve lo suyo.
No hay policies de escritura: solo escriben funciones `security definer`.

## 3. Funciones y jobs

| Objeto | Función |
|---|---|
| `fn_generate_platform_commission_invoices(date)` | Crea las facturas del período cerrado sobre las ventas (idempotente). |
| `fn_mark_overdue_platform_commissions()` | Pasa `pending` a `overdue` al vencer. |
| `platform_commission_summary()` | Resumen del panel admin. |
| `my_platform_commissions(org)` | Resumen de una academia. |
| `admin_set_commission_percent(p)` | Configura el %. |
| `admin_mark_platform_commission(id, status, ref)` | Corrección manual. |
| `admin_generate_platform_commissions()` | Recalcular el período a pedido. |

Jobs (`pg_cron`, hora Bolivia = UTC-4):

| Job | Cuándo |
|---|---|
| `platform-commissions-generate` | domingo 00:05 |
| `platform-commissions-overdue` | diario 00:10 |
| `platform-commissions-reminder` | domingo 08:00 |

El aviso del domingo inserta notificaciones in-app y push:

- a owner/admin de cada academia con factura pendiente o vencida (comisión
  sobre sus ventas);
- al admin de plataforma con el resumen y el recordatorio de revisar la
  comisión de PagosYa de membresías/publicaciones.

## 4. Pago con QR (comisión de Beat Dance)

- `create_checkout` con `kind: platform_commission` genera un intent sobre el
  **comercio de la plataforma** y devuelve el QR/enlace: el dinero entra a
  Beat Dance.
- Lo puede pedir el admin de plataforma o la academia dueña de la factura.
- El QR se genera **al abrirlo**, no en el job del domingo: los checkouts de
  PagosYa vencen a los 15 minutos.
- Al confirmarse el pago, el webhook (`pagosya_apply_checkout_completed`, rama
  `platform_commission`) marca la factura `paid`, registra un `payment` y avisa
  al admin.
- El admin también puede marcarla pagada a mano con una referencia.

## 5. Comisión de PagosYa de la plataforma

- `platform_commission_session` (solo admin) abre el detalle de comisión del
  comercio de la plataforma en PagosYa (componente `commission`), con el ciclo,
  la deuda y la liquidación.
- `admin_commission_session` hace lo mismo para el comercio de una academia.
- El branding del QR depende del modo del comercio en PagosYa
  (`payment_platform_config.branding_mode`: `powered_by_pagosya` | `white_label`).

## 6. UI

- **Panel admin → PagosYa:**
  - “Comisión de Beat Dance”: % editable, contador, total por cobrar, facturas,
    “Generar QR”, “Marcar pagada” y “Recalcular período”.
  - “Comisión PagosYa · plataforma”: abre la liquidación de PagosYa de la
    plataforma.
  - “Comercios afiliados”: botón `%` por academia para ver su comisión real.
- **Navegación admin:** badge con la cantidad de facturas por cobrar y resumen
  en el dashboard.
- **Panel academia → Cobros QR:** sección “Comisión de Beat Dance” con sus
  facturas y “Pagar con QR”.
