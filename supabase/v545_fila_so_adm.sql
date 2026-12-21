-- CPE v545 (21/12/2026) — quem marca exame (Sandra Perazzo) só põe na fila como "Sem cobrança" (ADMIDAD).
-- Vale só para login da área Exames que não é recepção, nem sala de exame, nem mestre/dono.
create or replace function public.agenda_fila_so_adm() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare adm uuid; marca boolean;
begin
  if auth.uid() is null then return new; end if;
  if new.status is distinct from 'chegou' then return new; end if;
  if tg_op = 'UPDATE' and old.status = 'chegou' and new.item_id is not distinct from old.item_id
     and new.guia_id is not distinct from old.guia_id and coalesce(new.valor,0) = coalesce(old.valor,0) then return new; end if;
  marca := coalesce(public.cpe_papel(),'') not in ('mestre','dono')
       and not public.cpe_idad_area('recepcao') and not public.cpe_idad_area('medico')
       and public.cpe_idad_area('exames')
       and not coalesce((select 'idad-idadexames' = any(p.abas) from public.perfis p where p.id = auth.uid()), false);
  if not marca then return new; end if;
  select id into adm from public.tiss_itens where codigo = 'ADMIDAD' limit 1;
  if new.item_id is distinct from adm or new.guia_id is not null or coalesce(new.valor,0) <> 0 or coalesce(new.pago,false) then
    raise exception 'Na fila, este login só coloca paciente como Sem cobrança (revalidar guia). Consulta e exame quem coloca é a recepção.';
  end if;
  return new;
end $$;

drop trigger if exists agenda_fila_so_adm on public.agenda;
create trigger agenda_fila_so_adm before insert or update on public.agenda
  for each row execute function public.agenda_fila_so_adm();
