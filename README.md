# Harry Downloads

Programa para Windows que baixa vídeos e músicas (YouTube, Instagram, Twitter/X, Spotify), encontra filmes de domínio público com legenda em português e mostra onde assistir.

## Instalar
1. Baixe **HarryDownloads.zip** na [última versão](../../releases/latest).
2. Extraia e execute **Instalar Harry Downloads.bat**.

O programa verifica as releases deste repositório a cada 3 horas e se atualiza sozinho.

## Como o código está organizado
O programa é distribuído como um arquivo único (`HarryDownloads.ps1`), mas o código fica dividido em partes na pasta `src/`. Depois de editar uma parte, rode `python ferramentas/montar.py` para gerar o arquivo único (o GitHub confere se os dois batem).

## Publicar uma nova versão
Altere `$AppVersion` em `src/00-inicio.ps1`, monte o arquivo e envie para `main`. O GitHub Actions monta o zip e cria a release `vX.Y.Z` automaticamente.

## Licença e assinatura
Código aberto sob a [licença MIT](LICENSE). Política de assinatura de código: [CODE_SIGNING.md](CODE_SIGNING.md).
