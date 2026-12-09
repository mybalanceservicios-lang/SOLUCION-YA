-- El cliente ya no pone precio al publicar (no sabe cuánto cuesta).
-- Quien se postula cotiza: precio fijo, o un estimado "entre X y Y".
-- initial_quote = precio fijo o el mínimo del rango; quote_max = máximo del rango.

alter table public.applications
  add column quote_type text not null default 'fixed',
  add column quote_max  numeric(12, 2);

alter table public.applications
  add constraint applications_quote_type_chk check (quote_type in ('fixed', 'range')),
  add constraint applications_quote_shape_chk check (
    (quote_type = 'fixed' and quote_max is null)
    or (quote_type = 'range' and quote_max > initial_quote and quote_max <= initial_quote * 3)
  );

comment on column public.applications.initial_quote is 'Precio fijo, o mínimo del rango estimado';
comment on column public.applications.quote_max is 'Máximo del rango estimado (solo quote_type = range)';
comment on column public.jobs.budget_estimate is 'En desuso: el cliente ya no carga presupuesto';
