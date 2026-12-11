-- Cualquier "@" en el chat cuenta como pasar el contacto (usuario de redes o mail).
do $mig$
declare d text;
begin
  d := pg_get_functiondef('private.offplatform_reason(text)'::regprocedure);
  if position('position(''@''' in d) = 0 then
    if (length(d) - length(replace(d, E'\nbegin\n', ''))) / length(E'\nbegin\n') <> 1 then raise exception 'begin no unico'; end if;
    d := replace(d, E'\nbegin\n', E'\nbegin\n  -- cualquier @ (usuario de redes o mail)\n  if position(''@'' in coalesce(p_text, '''')) > 0 then return ''contacto''; end if;\n');
    execute d;
  end if;
end $mig$;
