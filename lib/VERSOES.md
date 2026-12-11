# Bibliotecas do CPE – Sistema MR (versões travadas)

Desde a **CPE v495** (11/12/2026, Fase 0 da Diretriz Geral do ecossistema MR), as bibliotecas ficam guardadas aqui, no próprio repositório, em versão exata.
O sistema não depende mais de CDN externo (jsdelivr ou cdnjs) para abrir, e nenhuma atualização de terceiros chega ao hospital sem passar pela publicação controlada (PUBLICACAO.md).

| Biblioteca | Versão | Origem (registro npm) | Antes vinha de |
|---|---|---|---|
| @supabase/supabase-js | 2.120.0 | npm pack @supabase/supabase-js@2.120.0 → dist/umd/supabase.js | jsdelivr @2 (**sem versão travada**; resolvia para 2.120.0 em 11/12/2026) |
| pdf.js | 3.11.174 | npm pack pdfjs-dist@3.11.174 → build/pdf.min.js e pdf.worker.min.js | cdnjs 3.11.174 |
| fflate | 0.8.2 | npm pack fflate@0.8.2 → umd/index.js | jsdelivr 0.8.2 |
| SheetJS (xlsx) | 0.18.5 | npm pack xlsx@0.18.5 → dist/xlsx.full.min.js | jsdelivr 0.18.5 |
| jsPDF | 2.5.1 | npm pack jspdf@2.5.1 → dist/jspdf.umd.min.js | jsdelivr 2.5.1 |
| jsPDF-AutoTable | 3.8.2 | npm pack jspdf-autotable@3.8.2 → dist/jspdf.plugin.autotable.min.js | jsdelivr 3.8.2 |

**Para atualizar uma biblioteca:** baixe a versão nova numa pasta nova (`lib/nome@versao/`), troque o caminho no index.html, teste na homologação, faça a prévia e publique como versão nova. Nunca sobrescreva uma pasta existente.

## SHA-256 dos arquivos
```
c3b34f2e9f5e74d4d7d64e01cac7a0c01954c6c406414d42185c7b53d6875ddf  fflate@0.8.2/index.js
27a9c3b61843c6312b87f142d40fe77c0f0f054c9f3cdeccc4bfd5f3322859c8  jspdf-autotable@3.8.2/jspdf.plugin.autotable.min.js
98ccf17aa10c20bb1301762618fcc9b6ab3a4e7f26b6071d64d0b41154df3875  jspdf@2.5.1/jspdf.umd.min.js
5b5799e6f8c680663207ac5b42ee14eed2a406fa7af48f50c154f0c0b1566946  pdfjs@3.11.174/pdf.min.js
feabdf309770ed24bba31a5467836cdc8cf639c705af27d52b585b041bb8527b  pdfjs@3.11.174/pdf.worker.min.js
41d8bb734a812c41b876a55beb410fe817b5f3910effa2c0cae5199efdd1e474  supabase-js@2.120.0/supabase.js
c9506197caf809a075b6dee1da0d36fb19da7158ffe8a88e7b0c96c5d8623c99  xlsx@0.18.5/xlsx.full.min.js
```
