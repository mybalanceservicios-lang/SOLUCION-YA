-- Visita de diagnóstico: para trabajos que no se pueden presupuestar sin verlos
-- ("mi aire no enfría"). Es un trabajo aparte, a precio fijo, que se paga completo
-- en la app. Si después se contrata el arreglo, va como una segunda reserva.

-- 1) El cliente puede marcar que no sabe qué tiene (necesita diagnóstico)
alter table public.jobs add column needs_diagnosis boolean not null default false;

-- 2) Tercer tipo de presupuesto: 'visit' = visita de diagnóstico a precio fijo
alter table public.applications drop constraint applications_quote_type_chk;
alter table public.applications drop constraint applications_quote_shape_chk;
alter table public.applications
  add column visit_credited boolean not null default false,  -- "si hacemos el arreglo, te descuento la visita"
  add constraint applications_quote_type_chk check (quote_type in ('fixed', 'range', 'visit')),
  add constraint applications_quote_shape_chk check (
    (quote_type in ('fixed', 'visit') and quote_max is null)
    or (quote_type = 'range' and quote_max > initial_quote and quote_max <= initial_quote * 3)
  ),
  add constraint applications_visit_credit_chk check (quote_type = 'visit' or not visit_credited);

comment on column public.applications.initial_quote is 'Precio fijo, mínimo del rango estimado, o precio de la visita de diagnóstico';

-- 3) Reservas: la visita y el arreglo posterior son dos reservas de la misma postulación
alter table public.bookings drop constraint bookings_application_id_key;
alter table public.bookings
  add column kind text not null default 'job',
  add column parent_booking_id uuid references public.bookings (id),
  add constraint bookings_kind_chk check (kind in ('job', 'diagnosis')),
  add constraint bookings_diagnosis_no_advance_chk check (kind = 'job' or materials_advance = 0),
  add constraint bookings_parent_chk check (parent_booking_id is null or kind = 'job');
create unique index bookings_application_kind_key on public.bookings (application_id, kind);

comment on column public.bookings.kind is 'job = trabajo; diagnosis = visita de diagnóstico (precio fijo, se paga completa)';
comment on column public.bookings.parent_booking_id is 'Para un arreglo: la visita de diagnóstico que lo originó';
