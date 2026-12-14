-- CPE v514 (Renato 14/12/2026: "conserta em cadeia"): carteirinha corrigida na guia vai para o cadastro do paciente e os agendamentos dele no mesmo convênio.
-- Quem fatura (cpe_ve_tiss) nem sempre pode editar cadastro/agenda; a função faz só esta troca, só onde estava o número antigo.
create or replace function public.cpe_cart_cadeia(p_pac uuid, p_op uuid, p_velho text, p_novo text)
returns json language plpgsql security definer set search_path = public as $$
declare dv text := regexp_replace(coalesce(p_velho,''), '\D', '', 'g'); np int := 0; na int := 0;
begin
  if not public.cpe_ve_tiss() then raise exception 'sem permissão'; end if;
  if regexp_replace(coalesce(p_novo,''), '\D', '', 'g') = '' or dv = '' then raise exception 'carteirinha vazia'; end if;
  update public.idad_pacientes set carteirinha = p_novo
   where id = p_pac and regexp_replace(coalesce(carteirinha,''), '\D', '', 'g') in ('', dv);
  get diagnostics np = row_count;
  update public.agenda set carteira = p_novo
   where paciente_id = p_pac and operadora_id = p_op and status <> 'cancelado' and regexp_replace(coalesce(carteira,''), '\D', '', 'g') = dv;
  get diagnostics na = row_count;
  return json_build_object('paciente', np, 'agenda', na);
end $$;
revoke all on function public.cpe_cart_cadeia(uuid, uuid, text, text) from public, anon;
grant execute on function public.cpe_cart_cadeia(uuid, uuid, text, text) to authenticated;
