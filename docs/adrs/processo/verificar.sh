#!/usr/bin/env bash
# Confere as ADRs, o índice, os diagramas C4 e as restrições do desafio.
#
#   docs/adrs/processo/verificar.sh                  conjunto parcial: o que falta vira PENDENTE
#   docs/adrs/processo/verificar.sh --final          entrega completa: o que falta vira ERRO
#   docs/adrs/processo/verificar.sh --autoteste      introduz erros num clone temporário e confere se são pegos
#   docs/adrs/processo/verificar.sh --sem-plantuml   pula a compilação dos diagramas (precisa de Docker)
#
# Termina com 0 quando não há erro. Não altera nenhum arquivo do repositório.
#
# Não confere, e precisa de leitura humana: se o texto está certo, se o HLD e o C4 retratam o HEAD,
# se as decisões certas foram escolhidas e se o GitHub desenha o Mermaid.
#
# É mais rígido que o enunciado de propósito: seções em português, C4 com !include <C4/...>, Mermaid só com
# nós e setas rotuladas, aspas só para citação literal. No README e no diário, um hash ou caminho falso citado
# como exemplo de erro da IA precisa ser declarado: <!-- exemplo-falso: abc1234 app/Inventado.php -->
set -euo pipefail
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
exec python3 - "$@" <<'FIM_PY'
import os, re, subprocess, sys, tempfile, shutil
from concurrent.futures import ProcessPoolExecutor
from datetime import date
from functools import lru_cache
from pathlib import Path

BASE = '683762ff17c93179b597bb06c703a80d82d82d06'
PLANTUML = 'plantuml/plantuml:1.2026.10'
STATUS = {'Proposed', 'Accepted', 'Rejected', 'Deprecated', 'Superseded'}
INVERSO = {'supersedes': 'superseded by', 'superseded by': 'supersedes',
           'amends': 'amended by', 'amended by': 'amends'}
TERMOS = 'supersedes|superseded by|amends|amended by|depends on|relates to'
SECOES = ['Contexto', 'Opções consideradas', 'Decisão', 'Consequências', 'Evidências']
PERMITIDOS = [':!docs/adrs', ':!docs/HLD.md', ':!docs/c4', ':!README.md']
NOME_ADR = re.compile(r'^ADR-(\d{3})-[a-z0-9]+(?:-[a-z0-9]+)*\.md$')
EXT = r'\.(?:php|md|ya?ml|json|lock|sh|conf|js|css|scss|vue|ini|dist|xml|puml|example|sql|tf|toml|env)'
SECOES_HLD = ['objetivo técnico', 'arquitetura geral', 'componentes', 'fluxo de requisição', 'modelo de dados',
              'interfaces públicas', 'escalabilidade', 'segurança', 'observabilidade', 'riscos']
EXTINTOS = r'(?i)mailhog|minio|meilisearch|scout|tenants:migrate|x-clinica|search_path|schema por cl[ií]nica|\bvps\b'
RASTRO = re.compile(r'^(contexto/(?!LEIA-ME)|docs/ARQUITETURA\.md$|docs/postmortems/)')


class Repo:
    """Consultas ao git de uma raiz, feitas uma vez só."""

    def __init__(self, raiz):
        self.raiz = Path(raiz)
        self.commits, self.mensagens = {}, {}
        for reg in self.git('log', '--format=%H%x1f%ad%x1f%B%x1e', '--date=short', 'HEAD').split('\x1e'):
            if reg.strip():
                h, data, msg = reg.strip('\n').split('\x1f')
                self.commits[h], self.mensagens[h] = data, msg
        self.do_base = set(self.git('rev-list', BASE).split())
        self.historico = self.com_pastas(
            self.git('log', '--no-renames', '--name-only', '--format=', 'HEAD').splitlines())
        self.atuais = self.com_pastas(self.git('ls-tree', '-r', '--name-only', 'HEAD').splitlines())
        self.topo = {p.split('/')[0] for p in self.historico if '/' in p}
        self.remocoes = {}
        for reg in self.git('log', '--no-renames', '--diff-filter=D', '--name-only',
                            '--format=%x1e%H', 'HEAD').split('\x1e'):
            linhas = [l for l in reg.splitlines() if l]
            if linhas:
                self.remocoes[linhas[0]] = self.com_pastas(linhas[1:])
        self._conteudo = {}

    @staticmethod
    def com_pastas(arquivos):
        tudo = set()
        for a in filter(None, arquivos):
            partes = a.split('/')
            tudo.update('/'.join(partes[:i]) for i in range(1, len(partes) + 1))
        return tudo

    def executar(self, *args):
        return subprocess.run(['git', '-c', 'core.quotepath=off', *args], cwd=self.raiz,
                              capture_output=True, text=True)

    def git(self, *args):
        r = self.executar(*args)
        if r.returncode:
            raise RuntimeError(f'git {" ".join(args)}: {r.stderr.strip()}')
        return r.stdout

    def resolver(self, curto):
        """Hash completo, se o git o aceita e ele está no histórico da branch."""
        r = self.executar('rev-parse', '--verify', '--quiet', curto + '^{commit}')
        completo = r.stdout.strip()
        return completo if r.returncode == 0 and completo in self.commits else None

    def conteudo(self, caminho):
        """Texto no HEAD ou, se o arquivo saiu, na última versão antes da remoção."""
        if caminho not in self._conteudo:
            rev = 'HEAD'
            if caminho not in self.atuais:
                rev = next((h + '^' for h, arqs in self.remocoes.items() if caminho in arqs), 'HEAD')
            r = self.executar('show', f'{rev}:{caminho}')
            self._conteudo[caminho] = r.stdout if r.returncode == 0 else ''
        return self._conteudo[caminho]


def sem_cercas(texto):
    return re.sub(r'^( *)(```+|~~~+).*?^\1\2 *$', '', texto, flags=re.M | re.S)


def secao(texto, titulo, nivel=2):
    m = re.search(rf'^#{{{nivel}}} {re.escape(titulo)}[^\n]*\n(.*?)(?=^#{{1,{nivel}}} |\Z)', texto, re.M | re.S)
    return m.group(1).strip() if m else None


def blocos(texto):
    """Parágrafos, itens de lista (com as continuações) e linhas de tabela."""
    atual, saida = [], []
    for linha in texto.splitlines() + ['']:
        novo = re.match(r'\s*(?:[-*] |\d+\. |\||#)', linha)
        if (not linha.strip() or novo) and atual:
            saida.append('\n'.join(atual))
            atual = []
        if linha.strip():
            atual.append(linha)
    return saida


def itens(texto):
    return [b for b in blocos(texto or '') if re.match(r'\s*(?:[-*]|\d+\.) ', b)]


def hashes(texto):
    """Hashes citados soltos, entre crases, em comandos, em intervalos a..b e em links de commit."""
    marcados = ' '.join(re.findall(r'`[^`\n]+`|/commit/\w+', texto))
    limpo = re.sub(r'https?://(?!\S*/commit/)\S+', ' ', texto)
    achados = []
    for h in re.findall(r'(?<![0-9A-Za-z_])[0-9a-fA-F]{7,40}(?![0-9A-Za-z_])', limpo):
        if (re.search(r'\d', h) and re.search(r'[a-fA-F]', h)) or h in marcados:
            achados.append(h.lower())
    return list(dict.fromkeys(achados))


def caminhos(texto, topo):
    texto = re.sub(r'\]\([^)]*\)', ']', texto)
    texto = re.sub(r'https?://\S+', ' ', texto)
    achados = []
    for t in re.findall(r'`([^`\s]+)`', texto):
        t = re.sub(r':\d+(?:-\d+)?$', '', t).rstrip('/')
        if t.startswith(('/', '-', '$', '@')) or '\\' in t or '://' in t:
            continue
        if ('/' in t and t.split('/')[0] in topo) or re.search(EXT + '$', t):
            achados.append(t)
    fora = re.sub(r'`[^`\s]+`', ' ', texto)
    for t in re.findall(r'(?<![\w./<-])((?:[\w.-]+/)+[\w.-]*\w)', fora):
        if re.search(EXT + '$', t) or t.split('/')[0] in topo:
            achados.append(t)
    return list(dict.fromkeys(achados))


def citacoes(texto):
    return [c for par in re.findall(r'“([^”]+)”|"([^"\n]+)"', re.sub(r'\]\([^)]*\)', ']', texto))
            for c in par if len(c) >= 8]


@lru_cache(maxsize=None)
def normal(texto):
    return re.sub(r'\s+', ' ', re.sub(r'[*`_]|^> ?', '', texto, flags=re.M)).strip().lower()


class Verificador:
    def __init__(self, repo, final=False, plantuml=True):
        self.repo, self.raiz = repo, repo.raiz
        self.final, self.plantuml = final, plantuml
        self.erros, self.pendencias, self.adrs = [], [], {}
        self.rastros = None
        # Só o que vai para o fork: arquivo ignorado pelo git existe aqui, mas não lá.
        self.publicados = repo.com_pastas(
            repo.git('ls-files', '--cached', '--others', '--exclude-standard').splitlines())

    def erro(self, onde, msg):
        self.erros.append(f'{onde}: {msg}')

    def pendente(self, onde, msg):
        (self.erros if self.final else self.pendencias).append(f'{onde}: {msg}')

    # ---------- conferências comuns a qualquer documento ----------

    def alvo(self, arquivo, link):
        destino = (arquivo.parent / link.split('#')[0]).resolve()
        try:
            return destino, str(destino.relative_to(self.raiz.resolve()))
        except ValueError:
            return destino, None

    def links(self, arquivo, texto):
        nome = arquivo.relative_to(self.raiz)
        for link in re.findall(r'\]\(([^)\s]+)[^)]*\)', texto):
            if re.match(r'[a-z]+:', link):
                continue
            destino, rel = self.alvo(arquivo, link) if not link.startswith('#') else (arquivo, str(nome))
            if not destino.exists() or rel not in self.publicados:
                self.erro(nome, f'link quebrado: {link}')
            elif '#' in link and destino.suffix == '.md':
                ancora = link.split('#')[1]
                corpo = sem_cercas(destino.read_text())
                slugs = {}
                for t in re.findall(r'^#+ (.+)$', corpo, re.M):
                    slug = re.sub(r'[^\w\- ]', '', re.sub(r'\]\([^)]*\)', '', t).lower()).strip().replace(' ', '-')
                    # título repetido: o GitHub acrescenta -1, -2...
                    vezes = slugs[slug] = slugs.get(slug, -1) + 1
                    if vezes:
                        slugs[f'{slug}-{vezes}'] = 0
                if ancora not in slugs:
                    self.erro(nome, f'âncora inexistente: {link}')

    def evidencias(self, arquivo, texto, so_base=False, exemplos=False):
        nome = arquivo.relative_to(self.raiz)
        falsos = ' '.join(re.findall(r'<!-- exemplo-falso: (.+?) -->', texto)).split() if exemplos else []
        texto = re.sub(r'<!--.*?-->', ' ', texto, flags=re.S)
        for h in hashes(texto):
            if h in falsos:
                continue
            completo = self.repo.resolver(h)
            if not completo:
                self.erro(nome, f'hash inexistente no histórico: {h}')
            elif so_base and completo not in self.repo.do_base:
                self.erro(nome, f'hash fora do repositório base: {h}')
        for h, data in re.findall(r'`([0-9a-f]{7,40})` \((\d{4}-\d{2}-\d{2})', texto):
            completo = self.repo.resolver(h)
            if completo and self.repo.commits[completo] != data:
                self.erro(nome, f'data do commit {h} é {self.repo.commits[completo]}, não {data}')
        for c in caminhos(texto, self.repo.topo):
            if c not in self.repo.historico and c not in self.publicados and c not in falsos:
                self.erro(nome, f'caminho inexistente no histórico: {c}')

    def fontes(self, arquivo, bloco):
        achadas = caminhos(bloco, self.repo.topo)
        for link in re.findall(r'\]\(([^)\s]+)', bloco):
            if not re.match(r'[a-z]+:|#', link):
                _, rel = self.alvo(arquivo, link)
                if rel:
                    achadas.append(rel)
        return achadas

    def literais(self, arquivo, texto):
        """Toda citação entre aspas existe na fonte do próprio bloco ou, sem fonte ali, em algum rastro ou commit."""
        nome = arquivo.relative_to(self.raiz)
        if self.rastros is None:
            self.rastros = [p for p in sorted(self.repo.atuais)
                            if p.endswith('.md') and (RASTRO.match(p) or p == 'contexto/LEIA-ME.md')]
        for bloco in blocos(texto):
            fontes = self.fontes(arquivo, bloco)
            do_bloco = [self.repo.conteudo(f) for f in fontes]
            do_bloco += [self.repo.mensagens[c] for c in map(self.repo.resolver, hashes(bloco)) if c]
            base = [normal(t) for t in do_bloco] or [normal(self.repo.conteudo(r)) for r in self.rastros] + [
                normal(m) for m in self.repo.mensagens.values()]
            canais = [self.repo.conteudo(f) for f in fontes if f.startswith('contexto/slack/')]
            momentos = re.findall(r'(\d{4}-\d{2}-\d{2} \d{2}:\d{2})(?:, ([^\W\d_]+ [^\W\d_]+))?', bloco) if canais else []
            mensagens = []
            for quando, autor in momentos:
                achadas = [l for c in canais for l in c.splitlines() if l.startswith(f'[{quando}] {autor}')]
                if not achadas:
                    self.erro(nome, f'não há mensagem de {quando}{autor and " de " + autor} no canal citado')
                mensagens += achadas
            if mensagens:  # com horário, a citação tem de estar naquela mensagem, não só no canal
                base = [normal(m) for m in mensagens] + [normal(t) for t in do_bloco if t not in canais]
            for cit in citacoes(bloco):
                partes = [normal(p).strip(' .') for p in re.split(r'\[\.\.\.\]|\(\.\.\.\)|…', cit)]
                if not any(all(p in t for p in partes) for t in base):
                    self.erro(nome, f'citação não encontrada na fonte: "{cit[:70]}"')

    def arquivos_citados(self, nome, corpo):
        """Arquivo que saiu do HEAD diz em qual commit saiu."""
        for item in itens(corpo):
            m = re.match(r'\s*[-*] `([^`]+)`', item)
            if not m:
                self.erro(nome, f'item de Arquivos não começa com um caminho entre crases: {item.strip()[:60]}')
                continue
            c = m.group(1).rstrip('/')
            if c not in self.repo.historico:
                self.erro(nome, f'caminho inexistente no histórico: {c}')
                continue
            marca = re.search(r'removid[oa] em `([0-9a-f]{7,40})`', item)
            if c in self.repo.atuais and marca:
                self.erro(nome, f'{c} está no HEAD, mas foi marcado como removido')
            elif c not in self.repo.atuais and not marca:
                self.erro(nome, f'{c} não está no HEAD e falta "removido em `<hash>`"')
            elif marca:
                h = self.repo.resolver(marca.group(1))
                if h and c not in self.repo.remocoes.get(h, ()):
                    self.erro(nome, f'{marca.group(1)} não removeu {c}')

    # ---------- ADRs ----------

    def conferir_adrs(self):
        pasta = self.raiz / 'docs/adrs'
        nomes = sorted(p.name for p in pasta.glob('*') if p.is_file() and p.name.lower().startswith('adr'))
        for n in nomes:
            if not NOME_ADR.match(n):
                self.erro(n, 'nome fora do padrão ADR-NNN-titulo-em-kebab-case.md')
        nomes = [n for n in nomes if NOME_ADR.match(n)]
        numeros = [int(NOME_ADR.match(n).group(1)) for n in nomes]
        if numeros != list(range(1, len(numeros) + 1)):
            self.erro('docs/adrs', f'numeração com buraco ou repetida: {numeros}')
        if len(nomes) < 8:
            self.pendente('docs/adrs', f'{len(nomes)} ADR(s); o conjunto precisa de 8 a 16')
        if len(nomes) > 16:
            self.erro('docs/adrs', f'{len(nomes)} ADRs; o máximo é 16')
        for n in nomes:
            self.conferir_adr(pasta / n)
        anterior = None
        for num, a in sorted(self.adrs.items()):
            if a['data'] and anterior and a['data'] < anterior[1]:
                self.erro(a['nome'], f'data {a["data"]} vem antes da ADR-{anterior[0]} ({anterior[1]})')
            if a['data']:
                anterior = (num, a['data'])
        self.conferir_reciprocidade()

    def conferir_adr(self, arquivo):
        nome, texto = arquivo.name, arquivo.read_text()
        num = nome[4:7]
        a = self.adrs[num] = {'nome': nome, 'titulo': None, 'status': None, 'data': None, 'relacoes': []}

        m = re.match(r'# ADR-(\d{3}): (.+)\n', texto)
        if not m or m.group(1) != num:
            self.erro(nome, f'a primeira linha precisa ser "# ADR-{num}: Título"')
        else:
            a['titulo'] = m.group(2).strip()

        topo = texto.split('\n## ')[0]
        meta = {k: v.strip() for k, v in
                re.findall(r'^- \*\*([^*:]+):\*\*(.*(?:\n[ \t]+\S.*)*)', topo, re.M)}
        for campo in ('Status', 'Data', 'Decisores', 'Relações'):
            if not meta.get(campo):
                self.erro(nome, f'metadado ausente ou vazio: {campo}')
        a['status'] = meta.get('Status')
        if a['status'] and a['status'] not in STATUS:
            self.erro(nome, f'status inválido: {a["status"]}')
        try:
            bruta = meta.get('Data', '')
            if not re.fullmatch(r'\d{4}-\d{2}-\d{2}', bruta):
                raise ValueError
            date.fromisoformat(bruta)
            a['data'] = bruta
        except ValueError:
            self.erro(nome, f'data inválida, esperado AAAA-MM-DD: {bruta or "vazia"}')
        self.ler_relacoes(arquivo, a, meta.get('Relações', ''))

        titulos = [t.strip() for t in re.findall(r'^## (.+)$', texto, re.M)]
        for s in SECOES:
            if not secao(texto, s):
                self.erro(nome, f'seção ausente ou vazia: {s}')
        if [t for t in titulos if t in SECOES] != [s for s in SECOES if s in titulos]:
            self.erro(nome, 'seções fora da ordem do modelo')
        consequencias = secao(texto, 'Consequências') or ''
        for s in ('Positivas', 'Negativas'):
            if not secao(consequencias + '\n', s, 3):
                self.erro(nome, f'consequências sem a parte: {s}')
        for s in ('Opções consideradas', 'Consequências'):
            for item in blocos(secao(texto, s) or ''):
                if item.startswith('#'):
                    continue
                if item.startswith('|'):
                    self.erro(nome, f'tabela em {s}; use lista, com a fonte em cada item')
                    break
                if not (hashes(item) or self.fontes(arquivo, item) or 'Needs Input' in item):
                    self.erro(nome, f'item sem fonte em {s}: {item.strip()[:60]}')

        lacunas = secao(texto, 'Needs Input')
        fora = re.sub(r'^## Needs Input\n.*?(?=^## |\Z)', '', texto, flags=re.M | re.S)
        if 'Needs Input' in titulos and not itens(lacunas):
            self.erro(nome, 'seção Needs Input sem item dizendo o que falta saber')
        if ('Needs Input' in fora) != ('Needs Input' in titulos):
            self.erro(nome, 'Needs Input precisa aparecer no ponto da lacuna e na seção própria')
        for v in re.findall(r'(?i)needs[ -]input|precisa de (?:input|informaç\w+)|entrada necessária', texto):
            if v != 'Needs Input':
                self.erro(nome, f'marcação fora do termo exato Needs Input: {v}')

        evid = (secao(texto, 'Evidências') or '') + '\n'
        commits, arqs, rastros = (secao(evid, s, 3) or '' for s in ('Commits', 'Arquivos', 'Rastros'))
        if not hashes(commits):
            self.erro(nome, 'nenhum commit em Evidências')
        if not caminhos(arqs, self.repo.topo):
            self.erro(nome, 'nenhum arquivo em Evidências')
        self.arquivos_citados(nome, arqs)
        if a['data']:
            datas = {self.repo.commits.get(self.repo.resolver(h)) for h in hashes(commits)}
            de_rastro = any(a['data'] in item and any(a['data'] in self.datas_do_rastro(f)
                                                      for f in self.fontes(arquivo, item))
                            for item in itens(rastros))
            if a['data'] not in datas and not de_rastro:
                self.erro(nome, f'data {a["data"]} não coincide com commit nem rastro citado')

        self.evidencias(arquivo, texto, so_base=True)
        self.links(arquivo, texto)
        self.literais(arquivo, texto)

    def datas_do_rastro(self, caminho):
        """Data do documento ou das mensagens. Prazo citado no meio do texto não conta."""
        if not RASTRO.match(caminho):
            return []
        padrao = r'^\[(\d{4}-\d{2}-\d{2}) ' if '/slack/' in caminho else r'\*\*Data[^*]*\*\* (\d{4}-\d{2}-\d{2})'
        return re.findall(padrao, self.repo.conteudo(caminho), re.M)

    def ler_relacoes(self, arquivo, a, valor):
        if valor.lower() in ('', 'nenhuma'):
            return
        padrao = rf'\b({TERMOS}) \[ADR-(\d{{3}})[^\]]*\]\(([^)]+)\)'
        for termo, num, link in re.findall(padrao, valor):
            a['relacoes'].append((termo, num))
            if not Path(link).name.startswith(f'ADR-{num}-'):
                self.erro(a['nome'], f'relação com a ADR-{num} aponta para {link}')
            if num == a['nome'][4:7]:
                self.erro(a['nome'], 'relação da ADR com ela mesma')
        resto = re.sub(padrao, '', valor)
        if re.sub(r'[\s;,.\-*]', '', resto):
            self.erro(a['nome'], f'relação sem termo do curso ou sem link: {resto.strip(" ;,")}')
        if len(set(a['relacoes'])) != len(a['relacoes']):
            self.erro(a['nome'], 'relação repetida')

    def conferir_reciprocidade(self):
        for num, a in self.adrs.items():
            for termo, outro in a['relacoes']:
                b = self.adrs.get(outro)
                if not b:
                    self.erro(a['nome'], f'relação com ADR-{outro}, que não existe')
                    continue
                volta = INVERSO.get(termo)
                if volta and (volta, num) not in b['relacoes']:
                    self.erro(a['nome'], f'{termo} ADR-{outro}, mas a ADR-{outro} não diz {volta} ADR-{num}')
                if termo in ('supersedes', 'amends') and a['data'] and b['data'] and a['data'] < b['data']:
                    self.erro(a['nome'], f'{termo} ADR-{outro}, que é posterior')
            substituida = any(t == 'superseded by' for t, _ in a['relacoes'])
            if substituida != (a['status'] == 'Superseded'):
                self.erro(a['nome'], 'status Superseded e relação superseded by precisam andar juntos')

    # ---------- índice ----------

    def conferir_indice(self):
        arquivo = self.raiz / 'docs/adrs/README.md'
        if not arquivo.exists():
            return self.pendente('docs/adrs/README.md', 'índice ainda não existe')
        texto, nome = arquivo.read_text(), 'docs/adrs/README.md'
        ordem = []
        for linha in sem_cercas(texto).splitlines():
            m = re.search(r'\]\((?:\./)?(ADR-(\d{3})-[^)]+\.md)\)', linha)
            if not linha.startswith('|') or not m:
                continue
            celulas = [c.strip() for c in linha.strip().strip('|').split('|')]
            if not re.search(r'\b\d{4}-\d{2}-\d{2}\b', linha) or not any(c in STATUS for c in celulas):
                continue
            num = m.group(2)
            ordem.append(num)
            a = self.adrs.get(num)
            if not a or a['nome'] != m.group(1):
                self.erro(nome, f'linha do tempo aponta para {m.group(1)}, que não existe')
                continue
            for campo in ('status', 'data'):
                if a[campo] not in celulas:
                    self.erro(nome, f'{campo} da ADR-{num} difere dos metadados ({a[campo]})')
            if a['titulo'] and a['titulo'] not in linha:
                self.erro(nome, f'título da ADR-{num} difere do arquivo')
        if ordem != sorted(self.adrs):
            self.erro(nome, f'linha do tempo lista {ordem}, e as ADRs são {sorted(self.adrs)}')
        self.conferir_mermaid(nome, texto)
        self.conferir_descartados(nome, sem_cercas(texto))
        self.evidencias(arquivo, sem_cercas(texto))
        self.links(arquivo, sem_cercas(texto))
        self.literais(arquivo, sem_cercas(texto))

    def conferir_descartados(self, nome, texto):
        m = re.search(r'^## ([^\n]*(?:descartad|não viraram)[^\n]*)$', texto, re.M | re.I)
        linhas = [b for b in blocos(secao(texto, m.group(1)) or '') if re.match(r'\s*[-*|] ?', b)] if m else []
        validos = 0
        for l in linhas:
            if not hashes(l) and not any(RASTRO.match(c) for c in caminhos(l, self.repo.topo)):
                if l.startswith('|') and l not in linhas[:2]:
                    self.erro(nome, f'descartado sem evidência: {l[:60]}')
                continue
            if re.search(r'(?i)\b(?:estrutural|evidente|estável)\b', l):
                validos += 1
            else:
                self.erro(nome, f'descartado sem justificativa pelos 3 Es: {l[:60]}')
        if validos < 4:
            self.pendente(nome, f'{validos} descartado(s) com evidência e 3 Es; o mínimo é 4')

    def conferir_mermaid(self, nome, texto):
        diagramas = [d for d in re.findall(r'^```mermaid\n(.*?)^```', texto, re.M | re.S)
                     if re.match(r'\s*(?:%%.*\n\s*)*(?:graph|flowchart)\b', d)]
        if len(diagramas) != 1:
            return self.erro(nome, f'esperado 1 diagrama Mermaid (flowchart) de relações, há {len(diagramas)}')
        no = r'ADR-?(\d{3})(?:\["[^"]*"\]|\[[^\]"]*\]|\("[^"]*"\))?(?::::\w+)?'
        seta = r'\s*(?:-->|-\.->|==>|---)\s*(?:\|"?([^|"]+)"?\|\s*)?'
        setas = []
        for linha in map(str.strip, diagramas[0].splitlines()[1:]):
            linha = linha.rstrip(';')
            if not linha or linha.startswith('%%'):
                continue
            m = re.fullmatch(no + seta + no, linha)
            if m:
                setas.append((m.group(1), (m.group(2) or '').strip(), m.group(3)))
            elif re.fullmatch(no, linha):
                if re.match(r'ADR-?(\d{3})', linha).group(1) not in self.adrs:
                    self.erro(nome, f'nó do diagrama sem ADR: {linha}')
            else:
                self.erro(nome, f'linha do Mermaid fora do formato conferível (nó ou uma seta por linha): {linha}')
        declaradas = {(n, t, o) for n, a in self.adrs.items() for t, o in a['relacoes']}
        pares = {frozenset((n, o)) for n, _, o in declaradas}
        for de, termo, para in setas:
            if frozenset((de, para)) not in pares:
                self.erro(nome, f'seta sem relação nos metadados: ADR-{de} e ADR-{para}')
            elif not termo:
                self.erro(nome, f'seta sem o termo da relação: ADR-{de} e ADR-{para}')
            elif not ((de, termo, para) in declaradas or (para, INVERSO.get(termo, termo if termo == 'relates to' else ''), de) in declaradas):
                self.erro(nome, f'seta diz "ADR-{de} {termo} ADR-{para}", e os metadados não')
        desenhados = {frozenset((d, p)) for d, _, p in setas}
        for par in sorted(map(sorted, pares - desenhados)):
            self.erro(nome, f'relação dos metadados sem seta: ADR-{par[0]} e ADR-{par[1]}')

    # ---------- processo, HLD, README, C4 e restrições ----------

    def conferir_base_de_evidencias(self):
        arquivo = self.raiz / 'docs/adrs/processo/evidencias.md'
        if not arquivo.exists():
            return self.pendente('processo/evidencias.md', 'ainda não existe')
        texto, nome = arquivo.read_text(), 'processo/evidencias.md'
        for titulo in re.findall(r'^### (\d{3} .+)$', texto, re.M):
            corpo = secao(texto, titulo, 3) + '\n'
            if not hashes(secao(corpo, 'Commits', 4) or ''):
                self.erro(nome, f'decisão sem commit: {titulo}')
            if not caminhos(secao(corpo, 'Arquivos', 4) or '', self.repo.topo):
                self.erro(nome, f'decisão sem arquivo: {titulo}')
            self.arquivos_citados(nome, secao(corpo, 'Arquivos', 4))
        self.evidencias(arquivo, sem_cercas(texto), so_base=True)
        self.links(arquivo, sem_cercas(texto))
        self.literais(arquivo, sem_cercas(texto))

    def conferir_outros(self):
        for rel in ('docs/adrs/processo/diario.md', 'docs/HLD.md', 'README.md'):
            arquivo = self.raiz / rel
            if not arquivo.exists():
                self.pendente(rel, 'ainda não existe')
                continue
            texto = arquivo.read_text()
            if rel == 'README.md' and texto == self.repo.git('show', f'{BASE}:README.md'):
                self.pendente(rel, 'ainda é o enunciado')
                continue
            self.evidencias(arquivo, sem_cercas(texto), exemplos=rel != 'docs/HLD.md')
            self.links(arquivo, sem_cercas(texto))
            if rel == 'docs/HLD.md':
                self.conferir_hld(rel, arquivo, texto)
            if rel == 'README.md' and len(re.findall(r'^ *```', texto, re.M)) < 4:
                self.erro(rel, 'menos de 2 blocos de código; o desafio pede pelo menos 2 prompts')

    def conferir_hld(self, nome, arquivo, texto):
        titulos = re.findall(r'^## (.+)$', sem_cercas(texto), re.M)
        for s in SECOES_HLD:
            if not any(s in t.lower() and secao(texto, t) for t in titulos):
                self.erro(nome, f'seção ausente ou vazia: {s}')
        for linha in texto.splitlines():
            for c in caminhos(linha, self.repo.topo):
                if c in self.repo.historico and c not in self.repo.atuais and c not in self.publicados:
                    self.erro(nome, f'cita arquivo que não existe mais no HEAD: {c}')
        ligadas = set(re.findall(r'\]\([^)]*ADR-(\d{3})-', texto))
        if self.adrs and not any(self.adrs[n]['status'] == 'Accepted' for n in ligadas if n in self.adrs):
            self.erro(nome, 'não linka nenhuma ADR vigente')

    def conferir_c4(self):
        arquivos = sorted((self.raiz / 'docs/c4').glob('*.puml'))
        for nivel in '123':
            if not any(re.search(rf'(?<![a-z0-9])c{nivel}(?![0-9])', a.stem.lower()) for a in arquivos):
                self.pendente('docs/c4', f'falta o diagrama do nível {nivel} (nome com c{nivel})')
        for a in arquivos:
            texto = a.read_text()
            if not re.search(r'^!include\s+<C4/', texto, re.M):
                self.erro(a.name, 'não inclui a biblioteca C4 do PlantUML com !include <C4/...>')
            for termo in sorted({t.lower() for t in re.findall(EXTINTOS, texto)}):
                self.erro(a.name, f'mostra o que deixou de existir: {termo}')
        if not arquivos:
            return
        if not self.plantuml:
            return self.pendente('docs/c4', 'compilação pulada (--sem-plantuml)')
        if not shutil.which('docker'):
            return self.erro('docs/c4', 'sem Docker para compilar os diagramas; use --sem-plantuml para pular')
        r = subprocess.run(['docker', 'run', '--rm', '--network', 'none', '-v', f'{(self.raiz / "docs/c4").resolve()}:/c4:ro',
                            PLANTUML, '-checkonly', '/c4/*.puml'], capture_output=True, text=True)
        if r.returncode:
            fim = (r.stdout + r.stderr).strip().splitlines()[-1:] or ['sem mensagem']
            self.erro('docs/c4', f'plantuml -checkonly terminou com {r.returncode}: {fim[0]}')

    def conferir_restricoes(self):
        principal = 'main' if self.repo.executar('rev-parse', '--verify', '--quiet', 'main').returncode == 0 else 'origin/main'
        for ref in (principal, 'HEAD'):
            if self.repo.executar('merge-base', '--is-ancestor', BASE, ref).returncode:
                self.erro('restrições', f'o commit base não é ancestral de {ref}')
            fora = self.repo.executar('diff', '--stat', BASE, ref, '--', '.', *PERMITIDOS).stdout.strip()
            if fora:
                self.erro('restrições', f'{ref} mudou arquivos fora do permitido:\n{fora}')
        soltos = self.repo.git('diff', '--name-only', BASE, '--', '.', *PERMITIDOS).split('\n')
        soltos += self.repo.git('ls-files', '--others', '--exclude-standard', '--', '.', *PERMITIDOS).split('\n')
        if any(soltos):
            self.erro('restrições', f'mudança não commitada fora do permitido: {", ".join(filter(None, soltos))}')

    def rodar(self):
        self.conferir_adrs()
        self.conferir_indice()
        self.conferir_base_de_evidencias()
        self.conferir_outros()
        self.conferir_c4()
        self.conferir_restricoes()
        return self


# ---------- autoteste ----------

ATA19 = 'contexto/atas/2019-04-02-kickoff-tecnico.md'
ATA22 = 'contexto/atas/2022-05-20-reuniao-tenancy.md'
MODELO = {
    'ADR-001-postgresql.md': f'''# ADR-001: PostgreSQL

- **Status:** Accepted
- **Data:** 2019-04-01
- **Decisores:** Rafael Lima
- **Relações:** nenhuma

## Contexto
O projeto começou com o banco configurado (`c5c258b`).

## Opções consideradas
- Outras opções: Needs Input.

## Decisão
Usar PostgreSQL (`{ATA19}`): “o Rafael já deixou configurado”.

## Consequências
### Positivas
- Uma conexão padrão (`c5c258b`).
### Negativas
- Needs Input.

## Needs Input
- Quais bancos foram comparados.

## Evidências
### Commits
- `c5c258b` (2019-04-01): projeto inicial
### Arquivos
- `config/database.php`
### Rastros
- `{ATA19}` (2019-04-02)
''',
    'ADR-002-schema-por-clinica.md': f'''# ADR-002: Schema por clínica

- **Status:** Superseded
- **Data:** 2019-04-02
- **Decisores:** Helena Duarte, Rafael Lima
- **Relações:** superseded by [ADR-003](ADR-003-schema-unico.md); depends on [ADR-001](ADR-001-postgresql.md)

## Contexto
Dados de saúde (`{ATA19}`).

## Opções consideradas
- Coluna `clinica_id` (`{ATA19}`).

## Decisão
Um schema por clínica.

## Consequências
### Positivas
- Isolamento (`{ATA19}`).
### Negativas
- Migrations por schema (`797ec44`).

## Evidências
### Commits
- `7a4da6a` (2019-05-08): search_path no middleware
### Arquivos
- `app/Tenancy/GerenciadorSchemas.php` (removido em `827b1b7`)
### Rastros
- `{ATA19}` (2019-04-02)
- `contexto/slack/arquitetura.md` (2019-05-14 10:07): "testei com dois schemas aqui"
''',
    'ADR-003-schema-unico.md': f'''# ADR-003: Schema único

- **Status:** Accepted
- **Data:** 2022-05-20
- **Decisores:** Rafael Lima
- **Relações:** supersedes [ADR-002](ADR-002-schema-por-clinica.md)

## Contexto
O deploy travou (`docs/postmortems/2022-04-12-deploy-travado.md`).

## Opções consideradas
- RLS (`{ATA22}`).

## Decisão
Schema único com `tenant_id`.

## Consequências
### Positivas
- Migration única (`{ATA22}`).
### Negativas
- Consulta fora do escopo (`{ATA22}`).

## Evidências
### Commits
- `396964c` (2022-06-07): escopo global
### Arquivos
- `app/Tenancy/TenantScope.php`
### Rastros
- `{ATA22}` (2022-05-20): “Não foi motivo da escolha”
''',
    'README.md': '''# Índice

| Nº | Título | Status | Data |
|---|---|---|---|
| 001 | [PostgreSQL](ADR-001-postgresql.md) | Accepted | 2019-04-01 |
| 002 | [Schema por clínica](ADR-002-schema-por-clinica.md) | Superseded | 2019-04-02 |
| 003 | [Schema único](ADR-003-schema-unico.md) | Accepted | 2022-05-20 |

```mermaid
flowchart LR
  ADR001["ADR-001"]
  ADR003 -->|supersedes| ADR002
  ADR002 -->|depends on| ADR001
```
''',
}
C1 = '@startuml\n!include <C4/C4_Context>\nPerson(p, "Pessoa")\nSystem(s, "Sistema")\nRel(p, s, "Usa", "HTTPS")\n@enduml\n'
A1, A2, A3, IND = MODELO
HLD = '[ADR](adrs/ADR-003-schema-unico.md)\n' + ''.join(f'## {s.capitalize()}\ntexto\n' for s in SECOES_HLD)


def autoteste(origem):
    """Divide os casos entre processos, cada um com o próprio clone."""
    partes = min(4, os.cpu_count() or 1)
    with ProcessPoolExecutor(partes) as ex:
        saidas = [r for lote in ex.map(rodar_casos, [origem] * partes, range(partes), [partes] * partes) for r in lote]
    for _, _, texto in sorted(saidas):
        print(texto)
    certos = sum(certo for _, certo, _ in saidas)
    print(f'\n{certos} de {len(saidas)} casos corretos')
    return len(saidas) - certos


def rodar_casos(origem, parte, partes):
    """Cada caso parte de um conjunto válido, introduz um erro e exige a mensagem correspondente."""
    with tempfile.TemporaryDirectory(prefix='verificar-') as tmp:
        clone = Path(tmp) / 'repo'
        g = lambda *a: subprocess.run(['git', '-c', 'user.name=teste', '-c', 'user.email=teste@localhost', *a],
                                      cwd=clone, check=True, capture_output=True, text=True).stdout.strip()
        subprocess.run(['git', 'clone', '-q', '--shared', str(origem), str(clone)], check=True)
        g('checkout', '-q', '-B', 'main', BASE)
        repo, adrs = Repo(clone), clone / 'docs/adrs'

        def restaurar():
            g('reset', '-q', '--hard', BASE)
            g('clean', '-qfd')
            shutil.rmtree(adrs, ignore_errors=True)
            adrs.mkdir(parents=True)
            for n, t in MODELO.items():
                (adrs / n).write_text(t)

        def trocar(arq, de, para):
            def f():
                p = adrs / arq
                t = p.read_text()
                assert de in t, f'autoteste desatualizado: {de!r}'
                p.write_text(t.replace(de, para, 1))
            return f

        def gravar(rel, texto):
            def f():
                p = clone / rel
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text(texto)
            return f

        def commit_fora():
            gravar('app/novo.php', '<?php\n')()
            g('add', 'app/novo.php')
            g('commit', '-q', '-m', 'fora')

        def commit_solto():
            h = g('commit-tree', 'HEAD^{tree}', '-m', 'solto')[:12]
            trocar(A1, '`c5c258b` (2019-04-01): projeto', f'`c5c258b` e `{h}`: projeto')()

        def historico_reescrito():
            g('reset', '-q', '--soft', g('commit-tree', BASE + '^{tree}', '-m', 'raiz nova'))

        def varios(*fs):
            return lambda: [f() for f in fs]

        casos = [
            ('conjunto parcial válido passa', lambda: None, None),
            ('hash falso', trocar(A1, '`c5c258b` (2019-04-01): projeto', '`c5c258b` e `abc1234`: projeto'), 'hash inexistente no histórico: abc1234'),
            ('hash só de dígitos falso', trocar(A1, 'projeto inicial\n', 'e `1234567`\n'), 'hash inexistente no histórico: 1234567'),
            ('hash que existe, mas fora da branch', commit_solto, 'hash inexistente no histórico'),
            ('data do commit errada', trocar(A2, '(2019-05-08)', '(2019-05-09)'), 'data do commit 7a4da6a é 2019-05-08'),
            ('caminho inventado', trocar(A1, '- `config/database.php`', '- `config/database.php`\n- `app/Banco/Conexao.php`'), 'caminho inexistente no histórico: app/Banco/Conexao.php'),
            ('caminho inventado no texto corrido', trocar(A1, 'O projeto começou', 'Em app/Banco/Conexao.php o projeto começou'), 'caminho inexistente no histórico: app/Banco/Conexao.php'),
            ('arquivo removido sem aviso', trocar(A2, ' (removido em `827b1b7`)', ''), 'não está no HEAD e falta'),
            ('remoção atribuída ao commit errado', trocar(A2, 'removido em `827b1b7`', 'removido em `797ec44`'), '797ec44 não removeu'),
            ('arquivo atual marcado como removido', trocar(A3, 'TenantScope.php`', 'TenantScope.php` (removido em `827b1b7`)'), 'foi marcado como removido'),
            ('buraco na numeração', lambda: (adrs / A1).unlink(), 'numeração com buraco'),
            ('número repetido', gravar(f'docs/adrs/ADR-003-outra.md', MODELO[A3]), 'numeração com buraco ou repetida'),
            ('nome fora do padrão', gravar('docs/adrs/ADR-4-Banco.md', '# x\n'), 'nome fora do padrão'),
            ('datas fora de ordem', trocar(A3, '**Data:** 2022-05-20', '**Data:** 2019-04-01'), 'vem antes da ADR-002'),
            ('data fora do formato', trocar(A1, '**Data:** 2019-04-01', '**Data:** 01/04/2019'), 'data inválida'),
            ('data sem evidência', trocar(A3, '**Data:** 2022-05-20', '**Data:** 2022-05-21'), 'não coincide com commit nem rastro'),
            ('status traduzido', trocar(A1, 'Accepted', 'Aceito'), 'status inválido: Aceito'),
            ('metadado ausente', trocar(A1, '- **Decisores:** Rafael Lima\n', ''), 'metadado ausente ou vazio: Decisores'),
            ('seção ausente', trocar(A1, '## Decisão', '## Escolha'), 'seção ausente ou vazia: Decisão'),
            ('sem consequências negativas', trocar(A3, '### Negativas', '### Outras'), 'consequências sem a parte: Negativas'),
            ('ADR sem commit', trocar(A3, '- `396964c` (2022-06-07): escopo global', '- ver histórico'), 'nenhum commit em Evidências'),
            ('ADR sem arquivo', trocar(A3, '- `app/Tenancy/TenantScope.php`', '- ver código'), 'nenhum arquivo em Evidências'),
            ('consequência sem fonte', trocar(A3, f'- Migration única (`{ATA22}`).', '- Deploy mais simples.'), 'item sem fonte em Consequências'),
            ('citação inventada', trocar(A3, 'Não foi motivo da escolha', 'Foi para economizar'), 'citação não encontrada na fonte'),
            ('horário de mensagem inventado', trocar(A2, '2019-05-14 10:07', '2019-05-14 10:08'), 'não há mensagem de 2019-05-14 10:08'),
            ('Needs Input traduzido', trocar(A1, '- Outras opções: Needs Input.', '- Outras opções: precisa de informação (`c5c258b`).'), 'fora do termo exato Needs Input'),
            ('Needs Input sem a seção', trocar(A1, '## Needs Input\n- Quais bancos foram comparados.\n', ''), 'e na seção própria'),
            ('link quebrado', trocar(A1, 'O projeto começou', '[Código](../../app/Nada.php). O projeto começou'), 'link quebrado'),
            ('relação sem link', trocar(A2, '[ADR-001](ADR-001-postgresql.md)', 'ADR-001'), 'relação sem termo do curso ou sem link'),
            ('termo de relação desconhecido', trocar(A2, 'depends on', 'uses'), 'relação sem termo do curso ou sem link'),
            ('link da relação para outra ADR', trocar(A2, '[ADR-001](ADR-001-postgresql.md)', '[ADR-001](ADR-003-schema-unico.md)'), 'relação com a ADR-001 aponta para'),
            ('supersedes sem volta', varios(trocar(A2, 'superseded by [ADR-003](ADR-003-schema-unico.md); ', ''), trocar(A2, 'Superseded', 'Accepted')), 'não diz superseded by ADR-003'),
            ('amends sem volta', trocar(A3, 'supersedes [ADR-002]', 'amends [ADR-001](ADR-001-postgresql.md); supersedes [ADR-002]'), 'não diz amended by ADR-003'),
            ('substituída sem status Superseded', trocar(A2, 'Superseded', 'Accepted'), 'precisam andar juntos'),
            ('índice com status diferente', trocar(IND, 'Superseded', 'Accepted'), 'status da ADR-002 difere'),
            ('índice com título diferente', trocar(IND, '[PostgreSQL]', '[MySQL]'), 'título da ADR-001 difere'),
            ('índice sem uma ADR', trocar(IND, '| 001 | [PostgreSQL](ADR-001-postgresql.md) | Accepted | 2019-04-01 |\n', ''), 'linha do tempo lista'),
            ('seta a mais', trocar(IND, '  ADR002 -->|dep', '  ADR003 --> ADR001\n  ADR002 -->|dep'), 'seta sem relação nos metadados: ADR-003 e ADR-001'),
            ('seta a menos', trocar(IND, '  ADR002 -->|depends on| ADR001\n', ''), 'relação dos metadados sem seta: ADR-001 e ADR-002'),
            ('seta com sentido trocado', trocar(IND, 'ADR003 -->|supersedes| ADR002', 'ADR002 -->|supersedes| ADR003'), 'e os metadados não'),
            ('seta encadeada', trocar(IND, 'ADR003 -->|supersedes| ADR002', 'ADR003 --> ADR002 --> ADR001'), 'fora do formato conferível'),
            ('base de evidências sem arquivo', gravar('docs/adrs/processo/evidencias.md', '### 001 Banco\n#### Commits\n- `c5c258b`\n#### Arquivos\n- nenhum\n'), 'decisão sem arquivo'),
            ('código alterado sem commit', lambda: (clone / 'composer.json').write_text('{}'), 'mudança não commitada fora do permitido: composer.json'),
            ('arquivo novo fora do permitido', gravar('docs/GLOSSARIO.md', 'x'), 'mudança não commitada fora do permitido: docs/GLOSSARIO.md'),
            ('commit fora do permitido', commit_fora, 'main mudou arquivos fora do permitido'),
            ('histórico do base reescrito', historico_reescrito, 'o commit base não é ancestral de main'),
            ('C4 mínimo compila', gravar('docs/c4/horalis-c1.puml', C1), None),
            ('C4 com erro de sintaxe', gravar('docs/c4/horalis-c1.puml', C1.replace('"HTTPS")', '"HTTPS"')), 'plantuml -checkonly terminou com'),
            ('C4 sem a biblioteca', gravar('docs/c4/horalis-c1.puml', '@startuml\nA -> B\n@enduml\n'), 'não inclui a biblioteca C4'),
            ('hash falso dentro de comando', trocar(A1, 'O projeto começou', 'Ver `git show abc1234`. O projeto começou'), 'hash inexistente no histórico: abc1234'),
            ('hash falso em intervalo', trocar(A1, 'O projeto começou', 'Ver `abc1234..c5c258b`. O projeto começou'), 'hash inexistente no histórico: abc1234'),
            ('hash falso em link de commit', trocar(A1, 'O projeto começou', '[Commit](https://github.com/x/y/commit/abc1234). O projeto começou'), 'hash inexistente no histórico: abc1234'),
            ('arquivo inventado sem extensão conhecida', trocar(A1, '- `config/database.php`', '- `config/database.php`\n- `src/Banco`'), 'caminho inexistente no histórico: src/Banco'),
            ('caminho curto inventado sem crases', trocar(A1, 'O projeto começou', 'Em app/Inventado o projeto começou'), 'caminho inexistente no histórico: app/Inventado'),
            ('link para arquivo ignorado pelo git', varios(gravar('.env', 'X=1\n'), trocar(A1, 'O projeto começou', '[Env](../../.env). O projeto começou')), 'link quebrado: ../../.env'),
            ('data de um prazo da ata, não da reunião', trocar(A3, '**Data:** 2022-05-20', '**Data:** 2022-06-17'), 'não coincide com commit nem rastro'),
            ('autor da mensagem trocado', trocar(A2, '(2019-05-14 10:07)', '(2019-05-14 10:07, Rafael Lima)'), 'não há mensagem de 2019-05-14 10:07 de Rafael Lima'),
            ('citação de outra mensagem do canal', trocar(A2, '(2019-05-14 10:07)', '(2019-05-14 10:09)'), 'citação não encontrada na fonte'),
            ('parágrafo sem fonte nas opções', trocar(A3, '## Opções consideradas\n', '## Opções consideradas\nO time comparou várias.\n\n'), 'item sem fonte em Opções consideradas'),
            ('mapeamento solto em docs/adrs é aceito', gravar('docs/adrs/mapping.md', '# Mapa\n'), None),
            ('seta sem termo', trocar(IND, '-->|supersedes|', '-->'), 'seta sem o termo da relação'),
            ('estilo quebrado no Mermaid', trocar(IND, '  ADR001["ADR-001"]\n', '  ADR001["ADR-001"]\n  style ADR001 fill\n'), 'fora do formato conferível'),
            ('descartado sem os 3 Es', trocar(IND, '```mermaid', '## Candidatos descartados\n- Pint (`d179407`)\n\n```mermaid'), 'descartado sem justificativa pelos 3 Es'),
            ('README com exemplo falso declarado', gravar('README.md', '# P\n<!-- exemplo-falso: abc1234 -->\nA IA citou `abc1234`.\n```\na\n```\n```\nb\n```\n'), None),
            ('README com hash falso não declarado', gravar('README.md', '# P\nVer `abc1234`.\n```\na\n```\n```\nb\n```\n'), 'hash inexistente no histórico: abc1234'),
            ('âncora de título repetido', gravar('README.md', '# P\n## A\n## A\n[segundo](#a-1)' + '\n```\na\n```\n```\nb\n```\n'), None),
            ('âncora de repetição que não existe', gravar('README.md', '# P\n## A\n[segundo](#a-1)' + '\n```\na\n```\n```\nb\n```\n'), 'âncora inexistente: #a-1'),
            ('README sem prompts', gravar('README.md', '# P\noi\n'), 'menos de 2 blocos de código'),
            ('HLD oco', gravar('docs/HLD.md', 'oi\n'), 'seção ausente ou vazia: fluxo de requisição'),
            ('HLD completo no mínimo passa', gravar('docs/HLD.md', HLD), None),
            ('HLD cita arquivo removido', gravar('docs/HLD.md', HLD + '`app/Tenancy/GerenciadorSchemas.php`\n'), 'cita arquivo que não existe mais no HEAD'),
            ('HLD só linka ADR substituída', gravar('docs/HLD.md', HLD.replace('ADR-003-schema-unico', 'ADR-002-schema-por-clinica')), 'não linka nenhuma ADR vigente'),
            ('C4 com componente extinto', gravar('docs/c4/horalis-c1.puml', C1.replace('Sistema', 'MailHog')), 'mostra o que deixou de existir: mailhog'),
            ('conjunto parcial reprova com --final', lambda: None, '3 ADR(s); o conjunto precisa de 8 a 16'),
        ]
        saidas = []
        for i, (titulo, preparar, esperado) in list(enumerate(casos))[parte::partes]:
            restaurar()
            preparar()
            # O Repo é reaproveitado: nenhum caso cita commits criados durante o teste, exceto o solto, que não deve ser achado.
            erros = Verificador(repo, final='--final' in titulo).rodar().erros
            certo = any(esperado in e for e in erros) if esperado else not erros
            texto = f'{"ok   " if certo else "FALHA"} {titulo}'
            if not certo:
                texto += f'\n        esperado: {esperado or "nenhum erro"}\n        obtido:   {erros or "nenhum erro"}'
            saidas.append((i, certo, texto))
        return saidas


args = set(sys.argv[1:])
if args - {'--final', '--autoteste', '--sem-plantuml'}:
    sys.exit(f'opção desconhecida: {" ".join(args)}')
if '--autoteste' in args:
    sys.exit(1 if autoteste(Path.cwd()) else 0)
v = Verificador(Repo(Path.cwd()), '--final' in args, '--sem-plantuml' not in args).rodar()
for p in v.pendencias:
    print(f'PENDENTE  {p}')
for e in v.erros:
    print(f'ERRO      {e}')
print(f'\n{len(v.adrs)} ADR(s), {len(v.erros)} erro(s), {len(v.pendencias)} pendência(s)')
sys.exit(1 if v.erros else 0)
FIM_PY
