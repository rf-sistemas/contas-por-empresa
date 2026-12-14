-- CPE v512 (Renato 14/12/2026: "saber entre o que enviamos no XML e o que o plano aceitou/descontou/glosou").
-- Guarda no lote o que o plano devolveu (protocolo, situação e valores). Só acrescenta colunas; nada existente muda.
alter table public.tiss_lotes
  add column if not exists ret_lote_plano text,
  add column if not exists ret_protocolo text,
  add column if not exists ret_situacao text,
  add column if not exists ret_informado numeric,
  add column if not exists ret_glosado numeric,
  add column if not exists ret_liberado numeric,
  add column if not exists ret_guias integer,
  add column if not exists ret_em timestamptz;
