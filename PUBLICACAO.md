# Regra de publicação do CPE – Sistema MR

Vale para **qualquer programador ou IA** que publique neste repositório. Aprovada pelo Renato em 11/12/2026, na Fase 0 da Diretriz Geral do ecossistema MR.

O ramo `main` **é o site no ar** (GitHub Pages), usado pelo Hospital IDAD, pela NAFS e pelos CNPJs do Vinicius. Publicar errado afeta o atendimento.

## Antes de mexer
1. **Um sistema, uma frente de trabalho por vez.** Não publique se outra conversa ou outro programador estiver com uma versão do CPE em andamento.
2. Comece sempre da versão que está no ar: `git fetch origin main && git reset --hard origin/main`. Nunca copie um `index.html` guardado de antes.

## Ao preparar a versão
3. O número sobe **exatamente +1**: se no ar está a v494, a próxima é a v495. Ajuste a meta `rf-versao` e a const `SISTEMA.versao`.
4. Declare de qual versão você partiu, no `<head>`:
   `<meta name="rf-base" content="v494">` (a versão que estava no ar quando você começou).
5. Antes de publicar, confira:
   `python3 .github/guarda/guarda.py checar-arquivo index.html v494`
   (troque v494 pela versão no ar). Ele tem que responder **OK: pode publicar**.
6. Prévia em imagem aprovada pelo Renato antes de publicar (regra do projeto).

## Ao publicar
7. `git push origin HEAD:main`, **nunca** com `--force`.
8. Se o push for recusado (*rejected / non-fast-forward*), alguém publicou antes de você. **Pare.** Busque a versão nova, refaça a sua mudança por cima dela, use o número seguinte e mande a prévia de novo. Não junte os arquivos à mão nem use "theirs/ours".

## O que a guarda faz sozinha
A cada push no `main`, o GitHub Actions (`guarda-publicacao`) confere as regras 3 e 4 e se o push foi forçado.
- **Dentro da regra:** nada acontece.
- **Fora da regra:** o `index.html` volta automaticamente para o último publicado válido (commit marcado `[guarda]`) e abre um aviso (issue) explicando o motivo. O commit barrado continua no histórico para ser refeito.

A regra do `rf-base` passa a valer a partir da **v495**.
