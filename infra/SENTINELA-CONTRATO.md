# Sentinela MR — contrato entre a arquitetura central e cada sistema

Versão 1 · 11/12/2026 · aprovado pelo Renato o modelo de responsabilidades (arquitetura central e infraestrutura compartilhada: Claude/RF Sistemas · funcionalidades e auditoria local da NAFS: desenvolvedor da NAFS).

## 1. Princípio
O Sentinela é **um vigia central só** que lê a **ficha de saúde** que cada sistema publica. Ele não entra no código de nenhum sistema, não grava em tabela de sistema nenhum e **nunca corrige dado clínico ou financeiro**. Só avisa. Correção automática só a que estiver na lista branca da seção 6, sempre reversível.

## 2. O que cada sistema publica (no seu próprio banco)
Cada sistema (CPE/MR em `btbxqbozmrbbhjjpajbv`, NAFS em `nxyrdhgaaivcbgqinuoh`, e os próximos) expõe **uma função só-leitura**:

```
public.sentinela_ficha() returns jsonb   -- security definer, só service_role executa, tempo máximo 5 s
```

Formato da resposta (campos obrigatórios em negrito):

| campo | tipo | exemplo |
|---|---|---|
| **sistema** | texto (sigla) | "CPE", "NAF" |
| **versao_banco** | texto | "2026-12-11a" |
| **gerada_em** | timestamp UTC | |
| **checagens** | lista | ver abaixo |
| robos | lista {nome, ultimo_pulso, esperado_a_cada_min} | robôs do próprio sistema |

Cada item de `checagens`:
`{ "id": "agenda_sem_paciente", "nivel": "critico|alto|medio|baixo", "qtd": 0, "amostra": ["id1","id2"], "descricao": "Agendamento sem paciente vinculado" }`

Regras: `id` estável (não muda de nome entre versões) · `amostra` com no máximo 5 **identificadores internos**, nunca nome, CPF, telefone ou dado clínico do paciente · `qtd = 0` significa sem problema.

## 3. O que o Sentinela central faz
- A cada 5 min: chama `sentinela_ficha()` de cada banco, confere pulso dos robôs, resposta do site, últimas publicações (guarda do GitHub) e últimos backups (`backup_log`).
- Às 6h: relatório do dia ao Renato (o que mudou, o que continua aberto, backups e restaurações).
- Aviso imediato só para nível **crítico** (sistema fora, backup falhou, robô parado acima do limite, publicação barrada).
- Guarda o histórico no banco central de infraestrutura (fora do banco do hospital).

## 4. O que a NAFS faz (desenvolvedor da NAFS)
- Escreve as checagens de negócio da NAFS dentro de `sentinela_ficha()` no banco da NAFS, no formato acima.
- Mantém `robos_pulso` atualizado pelos robôs da NAFS (já existe a tabela).
- Não altera a função ou tabelas do banco do MR, nem o Sentinela central; pedido de mudança no contrato vem por escrito e o Renato aprova.
- Publica a NAFS só em `nafs/index.html`, com a série NAF e a guarda de publicação (NAF v9 em diante).

## 5. O que o MR faz (Claude/RF Sistemas)
- Mantém o Sentinela central, a guarda de publicação, os backups e este contrato.
- Escreve as checagens do CPE/MR em `sentinela_ficha()` no banco do MR.
- Não altera o banco nem o código da NAFS.

## 6. Correções automáticas permitidas (lista branca — começa vazia)
Nenhuma neste momento. Qualquer entrada nova precisa de: aprovação escrita do Renato, ser reversível, registrar antes/depois, e **nunca** tocar em dado clínico ou financeiro.

## 7. Segurança
- Chave de acesso de cada banco fica só no cofre do Sentinela central (nunca no código nem no repositório).
- A ficha não leva dado pessoal (LGPD). Amostras só com ids internos.
- Se um sistema não responder em 5 s, o Sentinela registra "sem ficha" e não insiste além de 3 tentativas.
