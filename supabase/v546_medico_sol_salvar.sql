-- CPE v546 (21/12/2026) — cadastro/correção de médico solicitante de fora (idad_medicos_sol) pela recepção e pela OS.
create or replace function public.medico_sol_salvar(p_crm text, p_uf text, p_nome text, p_corrige boolean default false)
returns public.idad_medicos_sol language plpgsql security definer set search_path = public, pg_temp as $$
declare c text := ltrim(regexp_replace(coalesce(p_crm,''),'\D','','g'),'0'); u text := upper(coalesce(nullif(trim(p_uf),''),'BA'));
        n text := upper(regexp_replace(trim(coalesce(p_nome,'')),'\s+',' ','g')); r public.idad_medicos_sol;
begin
  if not (public.cpe_ve_agenda() and public.cpe_edita()) then raise exception 'Sem permissão para cadastrar médico solicitante.'; end if;
  if c = '' then raise exception 'Informe o CRM.'; end if;
  if position(' ' in n) = 0 then raise exception 'Informe o nome completo do médico.'; end if;
  if p_corrige then
    update public.idad_medicos_sol set nome = n where crm = c and uf = u returning * into r;
    if r.id is null then raise exception 'Médico não encontrado para corrigir.'; end if;
  else
    insert into public.idad_medicos_sol (crm, uf, nome, origem) values (c, u, n, 'recepcao')
      on conflict (crm, uf) do nothing returning * into r;
    if r.id is null then raise exception 'O CRM %/% já está cadastrado. Procure e use Corrigir.', c, u; end if;
  end if;
  return r;
end $$;
revoke all on function public.medico_sol_salvar(text,text,text,boolean) from public, anon;
grant execute on function public.medico_sol_salvar(text,text,text,boolean) to authenticated;
