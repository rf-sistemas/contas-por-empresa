-- CPE v500 (14/12/2026) — "Quem criou (F11)": histórico de um atendimento/OS para a recepção.
-- Só LEITURA. Não altera dado nenhum. Mostra o que o registro protegido (cpe_auditoria) já guarda,
-- e só para quem já pode ver a agenda (cpe_ve_agenda()).
create or replace function public.cpe_agenda_historico(p_id uuid)
returns table(acao text, quem text, em timestamptz, campos text[])
language sql stable security definer set search_path = public as $$
  select x.acao,
         coalesce(nullif(p.nome,''), split_part(x.usuario_email,'@',1), 'sistema (importação/robô)'),
         x.em,
         case when x.acao = 'UPDATE' then array(
           select k from jsonb_object_keys(coalesce(x.depois,'{}'::jsonb)) k
           where (x.antes->k) is distinct from (x.depois->k) and k not in ('atualizado_em','updated_at') order by k) end
  from cpe_auditoria x left join perfis p on lower(p.email) = lower(x.usuario_email)
  where x.tabela = 'agenda' and x.registro_id = p_id and cpe_ve_agenda()
  order by x.em
$$;
revoke all on function public.cpe_agenda_historico(uuid) from public, anon;
grant execute on function public.cpe_agenda_historico(uuid) to authenticated;
-- Reverter: drop function public.cpe_agenda_historico(uuid);
