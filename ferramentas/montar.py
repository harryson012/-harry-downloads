#!/usr/bin/env python3
"""Monta o HarryDownloads.ps1 a partir das partes em src/ (e o caminho inverso).

O programa é distribuído como um arquivo único (é ele que o instalador e a
atualização automática copiam), mas para editar é mais seguro trabalhar em partes.

  python ferramentas/montar.py              junta src/*.ps1 -> HarryDownloads.ps1
  python ferramentas/montar.py --verificar  confere se HarryDownloads.ps1 bate com src/
  python ferramentas/montar.py --dividir    separa HarryDownloads.ps1 -> src/*.ps1
"""
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SRC = RAIZ / 'src'
SAIDA = RAIZ / 'HarryDownloads.ps1'

# (arquivo da parte, linha onde a parte começa; None = início do arquivo)
# Para títulos entre linhas de "=====", a parte começa na linha de "=====" de cima.
PARTES = [
    ('00-inicio.ps1', None),
    ('01-instalacao.ps1', '#  Instalação (atalhos na Área de Trabalho e no Menu Iniciar)'),
    ('02-comum.ps1', '#  Código compartilhado (roda na janela e nas tarefas em segundo plano)'),
    ('03-tarefas.ps1', '#  Tarefas em segundo plano'),
    ('04-janela.ps1', '#  Interface'),
    ('05-estado-e-atualizacoes.ps1', '# ---------- Estado ----------'),
    ('06-tutoriais-tema-avisos.ps1', '# ---------- Tutoriais ----------'),
    ('07-historico-e-fila.ps1', '# ---------- Histórico ----------'),
    ('08-previa-github-relatorio.ps1', '# ---------- Prévia do link ----------'),
    ('09-mensagens.ps1', '# ---------- Mensagens vindas das tarefas ----------'),
    ('10-interacoes.ps1', '# ---------- Interações ----------'),
    ('11-relogio-e-canais.ps1', '# ---------- Sair de verdade ----------'),
    ('12-historico-player-config.ps1', '# ---------- Histórico: busca, filtro e player ----------'),
    ('13-enviar-canva.ps1', '# ---------- Enviar arquivos ----------'),
    ('13b-pdf.ps1', '# ---------- Ferramentas de PDF ----------'),
    ('13c-conversor.ps1', '# ---------- Converter arquivos ----------'),
    ('13d-livros.ps1', '# ---------- Livros grátis ----------'),
    ('14-backup-e-novidades.ps1', '# ---------- Backup ----------'),
    ('14b-busca-e-menu.ps1', '# ---------- Busca rápida e menu do botão direito ----------'),
    ('15-inicio-da-janela.ps1', '# ---------- Início ----------'),
]


def ler_saida():
    return SAIDA.read_bytes().decode('utf-8-sig')


def montar_texto():
    falta = [n for n, _ in PARTES if not (SRC / n).exists()]
    if falta:
        sys.exit('Faltam partes em src/: ' + ', '.join(falta))
    return ''.join((SRC / n).read_bytes().decode('utf-8') for n, _ in PARTES)


def dividir():
    texto = ler_saida()
    linhas = texto.splitlines(keepends=True)
    inicios = []
    for nome, marca in PARTES:
        if marca is None:
            inicios.append(0)
            continue
        achou = [i for i, l in enumerate(linhas) if l.rstrip('\r\n') == marca]
        if len(achou) != 1:
            sys.exit(f'Marca de "{nome}" encontrada {len(achou)} vezes: {marca}')
        i = achou[0]
        if marca.startswith('#  ') and i > 0 and linhas[i - 1].startswith('# ====='):
            i -= 1
        inicios.append(i)
    if inicios != sorted(inicios):
        sys.exit('As partes estão fora de ordem no arquivo.')
    SRC.mkdir(exist_ok=True)
    for old in SRC.glob('*.ps1'):
        old.unlink()
    for k, (nome, _) in enumerate(PARTES):
        fim = inicios[k + 1] if k + 1 < len(PARTES) else len(linhas)
        (SRC / nome).write_bytes(''.join(linhas[inicios[k]:fim]).encode('utf-8'))
    if montar_texto() != texto:
        sys.exit('Erro: juntar as partes não reproduz o arquivo original.')
    print(f'{len(PARTES)} partes gravadas em src/.')


def main():
    arg = sys.argv[1] if len(sys.argv) > 1 else ''
    if arg == '--dividir':
        dividir()
    elif arg == '--verificar':
        if montar_texto() != ler_saida():
            sys.exit('HarryDownloads.ps1 não bate com as partes em src/. Rode: python ferramentas/montar.py')
        print('OK: HarryDownloads.ps1 bate com src/.')
    else:
        SAIDA.write_bytes(b'\xef\xbb\xbf' + montar_texto().encode('utf-8'))
        print('HarryDownloads.ps1 montado a partir de src/.')


if __name__ == '__main__':
    main()
