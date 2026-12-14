-- CPE v510 (Renato 14/12/2026): "um lugar para importar o que o plano não liberou para fazer a conciliação e recorrer ou reenviar".
-- Uma linha por guia que o plano recusou/glosou, vinda do relatório do plano (ex.: Relatório de erros do Planserv). Só acrescenta; não mexe em nada existente.
create table if not exists public.tiss_retornos (
  id uuid primary key default gen_random_uuid(),
  fatura_id uuid references public.tiss_faturas(id),
  lote_id uuid references public.tiss_lotes(id),
  lote_numero text,
  lote_situacao text,
  guia_id uuid references public.tiss_guias(id),
  numero_guia text not null,
  paciente_nome text,
  tipo_guia text,
  valor numeric,
  motivo text not null,
  situacao text not null default 'pendente' check (situacao in ('pendente','corrigida','reenviada','recurso','aceita')),
  obs text,
  arquivo_path text,
  criado_por uuid default auth.uid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);
create index if not exists tiss_retornos_fatura on public.tiss_retornos(fatura_id);
create index if not exists tiss_retornos_guia on public.tiss_retornos(guia_id);
alter table public.tiss_retornos enable row level security;
drop policy if exists tiss_retornos_tiss on public.tiss_retornos;
create policy tiss_retornos_tiss on public.tiss_retornos for all using ((select public.cpe_ve_tiss())) with check ((select public.cpe_ve_tiss()));
revoke all on public.tiss_retornos from anon, public;
grant select, insert, update on public.tiss_retornos to authenticated;
