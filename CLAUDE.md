# Instruções para IA neste repositório (CPE – Sistema MR)

- Este repositório publica DOIS sistemas: CPE (index.html) e NAFS (nafs/index.html), com séries de versão próprias. Mexa só no do seu projeto.
- Antes de qualquer publicação, leia e siga **PUBLICACAO.md**. É obrigatório: o `main` é o site no ar de um hospital.
- Em resumo:
  - parta sempre de `origin/main` atualizado;
  - suba a versão exatamente +1;
  - declare `<meta name="rf-base" content="vXXX">` com a versão que estava no ar;
  - rode `python3 .github/guarda/guarda.py checar-arquivo index.html vXXX`;
  - nunca use `--force`;
  - se o push for recusado, pare e refaça por cima da versão nova.
- Prévia em imagem aprovada pelo Renato antes de publicar. Sempre informe "CPE vXXX" ao entregar.
- Não altere dados clínicos ou financeiros em massa sem autorização explícita do Renato. Não junte pacientes duplicados herdados do Smart (decisão de 11/12/2026).
- Banco: Supabase `btbxqbozmrbbhjjpajbv`. Nunca use o banco da RF.
