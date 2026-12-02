<#
    Harry Downloads 1.0
    Baixa vídeos e músicas (YouTube, Instagram, Twitter/X, TikTok, Facebook,
    SoundCloud, Twitch, Vimeo, Spotify) e
    filmes, séries e desenhos em domínio público (Internet Archive).

    Instalar:  powershell -ExecutionPolicy Bypass -File HarryDownloads.ps1 -Install
    Ou simplesmente dê dois cliques em "Instalar Harry Downloads.bat".
#>
param([switch]$Install, [switch]$Diagnose, [switch]$Tray, [switch]$SelfTest, [string]$Acao, [string]$Arquivo, [string]$BuildTypes)
$script:t0 = [Diagnostics.Stopwatch]::StartNew()

$AppName    = 'Harry Downloads'
$AppVersion = '1.15.0'
# O que mudou em cada versão (aparece na tela "Novidades" e nas notas da release)
$Novidades = [ordered]@{
    '1.15.0' = @(
        'Nova aba Livros grátis: busque e baixe livros em domínio público ou liberados, do Project Gutenberg e do Internet Archive.',
        'Baixe em EPUB (celular e leitores), PDF ou texto; os livros vão para a pasta Livros e aparecem no Histórico.'
    )
    '1.14.0' = @(
        'Ferramentas de PDF: nova opção "Word em PDF", que converte documentos .docx, .doc, .rtf, .odt e .txt em PDF.',
        'Usa o Microsoft Word ou o LibreOffice (gratuito) que estiver instalado no computador.',
        'Também no botão direito do mouse em documentos do Word: "Converter em PDF".'
    )
    '1.13.2' = @(
        'Abre mais rápido: as partes internas já vêm prontas, então a primeira abertura depois de instalar ou atualizar não demora mais que as outras.',
        'Ao clicar no ícone aparece na hora uma telinha "Abrindo...", até a janela do programa ficar pronta.'
    )
    '1.13.1' = @(
        'Converter: nova opção "Diminuir vídeo", que comprime o vídeo para caber num tamanho (16 MB, 25 MB do Gmail, 50 MB, 100 MB ou outro).',
        'Também no botão direito do mouse em vídeos: "Diminuir vídeo (WhatsApp, e-mail)".'
    )
    '1.13.0' = @(
        'Nova aba Converter vídeo e áudio: vídeo para MP4, ou só o áudio em MP3, M4A ou WAV.',
        'PDF: numerar páginas, colocar marca d''água e transformar páginas em imagens JPG ou PNG.',
        'Agende a fila de downloads para começar num horário (por exemplo, de madrugada).',
        'Botão direito do mouse no Windows: abra PDFs, imagens, vídeos e músicas direto na ferramenta certa.',
        'Busca rápida: aperte Ctrl+K e digite o que quer fazer.',
        'Visual: fila de downloads em cartões com miniatura, chaves liga/desliga, barras de rolagem finas e barra de status mais limpa.'
    )
    '1.12.1' = @(
        'Ferramentas de PDF: a opção "JPG e PNG em PDF" converte imagens em um PDF só ou em um PDF para cada imagem.',
        'Em "Juntar", dá para misturar PDFs com imagens JPG e PNG: as imagens viram páginas.'
    )
    '1.12.0' = @(
        'Nova aba Ferramentas de PDF: junte vários PDFs em um, separe páginas e transforme fotos em PDF.',
        'Edite as páginas vendo as miniaturas: gire, mude de ordem ou apague.',
        'Coloque ou tire a senha de um PDF. Tudo é feito no seu computador, sem enviar nada para a internet.'
    )
    '1.11.1' = @(
        'Os emojis que restavam viraram ícones nítidos: botões, listas de escolha, boas-vindas e novidades.',
        'A lista de arquivos para enviar mostra ícones de pasta e de arquivo no mesmo estilo.'
    )
    '1.11.0' = @(
        'Visual novo: ícones nítidos no menu e nos formatos, no lugar dos emojis.',
        'O menu mostra a aba aberta com uma barrinha na cor escolhida, e o logo ganhou um selo.',
        'O aviso das ferramentas fica num cartão no pé do menu, e os botões respondem ao clique.'
    )
    '1.10.0' = @(
        'Listas com a linha selecionada no visual do programa, também no modo escuro.',
        'Perfis de um clique na aba Baixar: Música para o carro, Podcast leve, Vídeo para WhatsApp e Melhor qualidade.',
        'A fila de downloads fica salva: se o computador desligar no meio, ela volta na próxima vez que o programa abrir e continua de onde parou.',
        'Quem instala o programa pela primeira vez vê um passo a passo rápido: pasta, aparência e como baixar.'
    )
    '1.9.0' = @(
        'As caixas de escolha (tema, qualidade, prazo do link etc.) agora seguem o visual do programa, também no modo escuro.',
        'Botão Usar no Canva no Histórico: abre o Canva e deixa o arquivo pronto para colocar no seu design.',
        'Enviar arquivos: prévia das fotos e vídeos escolhidos, e prazos que funcionam de verdade (sem prazo, 3 dias ou 1 hora).',
        'Relatar erro no GitHub: um clique abre o relato já preenchido com os detalhes técnicos (sem dados pessoais).',
        'O programa abre mais rápido: as partes internas ficam prontas depois da primeira vez.'
    )
    '1.8.5' = @(
        'No menu, Filmes e séries livres subiu para logo abaixo de Baixar vídeos e músicas, e Enviar arquivos foi para o lugar dele.'
    )
    '1.8.4' = @(
        'Envio de arquivos em redes de empresa ou escola: o programa passa a aceitar os certificados de segurança instalados no Windows.'
    )
    '1.8.3' = @(
        'Envio de arquivos mais resistente: se um serviço de envio estiver bloqueado pelo antivírus ou pela rede, o programa tenta outros (Temp.sh, Litterbox, tmpfiles.org) e avisa por qual enviou.'
    )
    '1.8.2' = @(
        'Corrigido o envio de arquivos com vírgula ou acento no nome, quando a conexão segura do Windows falha.'
    )
    '1.8.1' = @(
        'Corrigido o erro "Não foi possível criar um canal seguro para SSL/TLS" ao enviar arquivos: se a conexão segura do Windows falhar, o programa envia de outro jeito.'
    )
    '1.8.0' = @(
        'Nova aba Enviar arquivos: mande arquivos e pastas grandes para qualquer pessoa. O programa envia para a internet e te dá um link para compartilhar.',
        'O link pode ser copiado, enviado por e-mail ou pelo WhatsApp, e os envios ficam guardados na lista de enviados.'
    )
    '1.7.6' = @(
        'Corrigido o erro "Acesso negado" ao abrir o programa depois de instalar ou atualizar: se o Windows ou o antivírus bloquear o atalho, o programa abre de outro jeito e refaz o atalho.'
    )
    '1.7.5' = @(
        'Sempre que você fecha a janela, aparece um aviso de que o Harry Downloads continua aberto, minimizado ao lado do relógio.'
    )
    '1.7.4' = @(
        'Instalador e atalho do programa agora vêm prontos e identificados (nome, versão e autor), o que reduz alarmes falsos de antivírus.'
    )
    '1.7.3' = @(
        'Novo instalador em um único arquivo (HarryDownloads-Instalador.exe), fácil de repassar para outras pessoas.',
        'A instalação ficou mais resistente: o atalho do programa é criado mesmo quando o primeiro método do Windows falha.'
    )
    '1.7.2' = @(
        'Configurações mais simples: a opção de instalar as atualizações sozinho foi para o quadro Atualizações.'
    )
    '1.7.1' = @(
        'Na escolha da cor do programa, cada opção agora mostra uma bolinha com a própria cor.'
    )
    '1.7.0' = @(
        'Downloads ao mesmo tempo: a fila baixa até 3 itens de uma vez (escolha em Configurações).',
        'Canais seguidos: siga canais e playlists, e o programa baixa sozinho os vídeos novos.',
        'Histórico com busca, filtros e um player para ouvir e assistir sem sair do programa.',
        'Aviso quando você tenta baixar algo que já está na pasta, e pasta organizada em Vídeos e Músicas, por site.',
        'Ícone perto do relógio: ao fechar a janela, o programa continua lá e oferece baixar os links que você copiar.',
        'Opção de abrir junto com o Windows, escolha da cor do programa e backup do histórico e das configurações.'
    )
    '1.6.2' = @(
        'Configurações mais simples: as ferramentas se atualizam sozinhas e as chaves de legendas e de Onde assistir já vêm prontas, então esses campos saíram da tela.',
        'O nome Harry Downloads aparece inteiro no menu da esquerda.'
    )
    '1.6.1' = @(
        'No modo escuro, os ícones e os nomes dos formatos (Vídeo, MP3 e M4A) agora aparecem em branco.'
    )
    '1.6.0' = @(
        'Agora baixa também do TikTok, Facebook, SoundCloud, Twitch e Vimeo.',
        'As músicas (MP3 e M4A) vêm com capa quadrada, artista, título, álbum e número da faixa.',
        'O motor de download se atualiza sozinho toda semana, e quando um download falha o programa se atualiza e tenta de novo.',
        'Esta tela de Novidades: depois de cada atualização você vê o que mudou.'
    )
    '1.5.7' = @(
        'O endereço de atualização no GitHub já vem configurado e não aparece mais para edição.',
        'Histórico foi para cima de Tutoriais no menu.'
    )
}
$AppDir     = Join-Path $env:LOCALAPPDATA 'HarryDownloads'
$Tools      = Join-Path $AppDir 'ferramentas'
$ConfigPath = Join-Path $AppDir 'config.json'
$IconPath   = Join-Path $PSScriptRoot 'HarryDownloads-icone.ico'
if (-not (Test-Path -LiteralPath $IconPath)) { $IconPath = Join-Path $PSScriptRoot 'HarryDownloads.ico' }

