# Code signing policy / Política de assinatura de código

Free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

*(Status: application pending. Until the project is approved, release binaries are unsigned.)*

## Scope / O que é assinado

- `HarryDownloads-Instalador.exe` (installer)
- `Harry Downloads.exe` (launcher installed on the user's computer)

Only files built by GitHub Actions from this public repository (`.github/workflows/release.yml`, files in `instalador/`) are submitted for signing. Third-party tools that the program downloads at runtime (yt-dlp, Deno, FFmpeg) are not signed with this certificate.

## Team roles / Funções

- Committers and reviewers: [harryson012](https://github.com/harryson012)
- Approvers: [harryson012](https://github.com/harryson012)

Every signing request is approved manually by the approver.

## Privacy policy / Privacidade

This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it. It connects to the sites the user asks it to download from or send files to, and to GitHub (releases of this repository) to check for updates.

O programa só se conecta à internet para o que você pede (baixar de um site, enviar um arquivo) e para procurar atualizações nas versões publicadas neste repositório.
