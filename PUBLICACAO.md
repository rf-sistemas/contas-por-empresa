# Regra de publicação do CPE – Sistema MR

Vale para **qualquer programador ou IA** que publique neste repositório. Aprovada pelo Renato em 11/12/2026, na Fase 0 da Diretriz Geral do ecossistema MR.

O ramo `main` **é o site no ar** (GitHub Pages), usado pelo Hospital IDAD, pela NAFS e pelos CNPJs do Vinicius. Publicar errado afeta o atendimento.

Este repositório publica **dois sistemas**, cada um com a sua série de versão:

| Arquivo | Sistema | Série | Regra `rf-base` a partir de |
|---|---|---|---|
| `index.html` | CPE – Sistema MR | CPE vNNN | CPE v495 |
| `nafs/index.html` | NAF – Sistema NAFS | NAF vN | NAF v9 |

**Isolamento:** quem publica o MR não mexe em `nafs/`, e quem publica a NAFS não mexe no `index.html` da raiz, a não ser que as duas equipes tenham combinado antes. Se uma publicação de um sistema for barrada, a guarda volta **só aquele sistema**; o outro continua no ar como estava.

## Antes de mexer
1. **Um sistema, uma frente de trabalho por vez.** Não publique se outra conversa ou outro programador estiver com uma versão do CPE em andamento.
2. Comece sempre da versão que está no ar: `git fetch origin main && git reset --hard origin/main`. Nunca copie um `index.html` guardado de antes.

## Ao preparar a versão
3. O número sobe **exatamente +1**: se no ar está a v494, a próxima é a v495. Ajuste a meta `rf-versao` e a const `SISTEMA.versao`.
4. Declare de qual versão você partiu, no `<head>`:
   `<meta name="rf-base" content="v494">` (a versão que estava no ar quando você começou).
5. Antes de publicar, confira:
   `python3 .github/guarda/guarda.py checar-arquivo index.html v494` (MR) ou
   `python3 .github/guarda/guarda.py checar-arquivo nafs/index.html v8` (NAFS)
   (troque pela versão que está no ar). Ele tem que responder **OK: pode publicar**.
6. Prévia em imagem aprovada pelo Renato antes de publicar (regra do projeto).

## Ao publicar
7. `git push origin HEAD:main`, **nunca** com `--force`.
8. Se o push for recusado (*rejected / non-fast-forward*), alguém publicou antes de você. **Pare.** Busque a versão nova, refaça a sua mudança por cima dela, use o número seguinte e mande a prévia de novo. Não junte os arquivos à mão nem use "theirs/ours".

## O que a guarda faz sozinha
A cada push no `main`, o GitHub Actions (`guarda-publicacao`) confere as regras 3 e 4 e se o push foi forçado.
- **Dentro da regra:** nada acontece.
- **Fora da regra:** o `index.html` volta automaticamente para o último publicado válido (commit marcado `[guarda]`) e abre um aviso (issue) explicando o motivo. O commit barrado continua no histórico para ser refeito.

A regra do `rf-base` passa a valer a partir da **CPE v495** e da **NAF v9**.

**Publicar só depois da guarda:** quando o Pages estiver configurado em *Settings > Pages > Source: GitHub Actions*, o site passa a ser publicado **somente** pelo job `publicar`, e só se a guarda aprovar. Assim, uma publicação errada nunca chega ao ar. Enquanto estiver em *Deploy from a branch*, a guarda age logo depois da publicação.


## Publicação pelo GitHub Actions (12/12/2026)
O GitHub Pages publica só pelo workflow `guarda-publicacao`. Uma versão só vai ao ar depois que a guarda aprova.

## Se o "publicar" falhar no deploy-pages (12/12/2026)
Se a guarda aprovou mas o passo `deploy-pages` falhou (erro "Fetching artifact metadata failed"), **não use "Re-run failed jobs"**: a nova tentativa sobe um segundo artefato `github-pages` e falha de novo ("Multiple artifacts"). Faça um novo push no `main` que não mexa em `index.html` nem em `nafs/index.html` (ex.: uma nota neste arquivo); a guarda aprova e o site é publicado com o que já está no `main`.

Ocorrência 14/12/2026: CPE v495 (987331e) — guarda aprovou, deploy-pages falhou ("No artifacts named github-pages"); republicado com este push.

Ocorrência 15/12/2026: CPE v524 (7c785d8) — guarda aprovou, deploy-pages falhou ("No artifacts named github-pages"); republicado com este push.
