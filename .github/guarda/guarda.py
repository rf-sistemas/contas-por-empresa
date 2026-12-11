#!/usr/bin/env python3
"""Guarda de publicação do CPE – Sistema MR (Fase 0 da Diretriz Geral do ecossistema MR, 11/12/2026).

Impede concorrência e sobrescrita de versões no ramo main (que é o site no ar).
Regras para cada commit que muda o index.html:
  R1. a versão (meta rf-versao) sobe exatamente +1 em relação à versão anterior no main;
  R2. a partir da v495, o index.html declara de qual versão partiu (meta rf-base) e ela tem
      que ser a versão que estava no ar (anterior no main) — quem partiu de cópia velha é barrado;
  R3. push forçado (reescrever o histórico do main) é proibido.
Em violação: o index.html volta para o último publicado válido (commit automático marcado
[guarda]) e abre-se um aviso (issue) no repositório. Nada é apagado: o commit barrado fica no
histórico para ser refeito por cima da versão certa.

Uso:  guarda.py verificar <sha_antes> <sha_depois> [forcado]
      guarda.py checar-arquivo <index.html> <versao_no_ar>     (antes de publicar, local)
"""
import re, subprocess, sys

INICIO_RF_BASE = 495   # a regra R2 vale a partir desta versão
RX_V = re.compile(r'<meta name="rf-versao" content="v(\d+)">')
RX_B = re.compile(r'<meta name="rf-base" content="v(\d+)">')


def versao(txt):
    m = RX_V.search(txt or "")
    return int(m.group(1)) if m else None


def base(txt):
    m = RX_B.search(txt or "")
    return int(m.group(1)) if m else None


def checar(anterior_txt, novo_txt):
    """Devolve lista de problemas (vazia = ok) para uma troca de index.html."""
    p = []
    va, vn = versao(anterior_txt), versao(novo_txt)
    if vn is None:
        return ["o index.html novo não tem a meta rf-versao"]
    if va is not None and vn != va + 1:
        p.append(f"versão v{vn} não é a seguinte da que estava no ar (v{va}); o certo seria v{va + 1}")
    if vn >= INICIO_RF_BASE:
        b = base(novo_txt)
        if b is None:
            p.append(f"v{vn} não declara de qual versão partiu (falta <meta name=\"rf-base\" content=\"v{va}\">)")
        elif va is not None and b != va:
            p.append(f"v{vn} foi feita a partir da v{b}, mas no ar estava a v{va}: publicaria por cima do trabalho de outra pessoa")
    return p


def git(*a):
    return subprocess.run(["git", *a], capture_output=True, text=True)


def arquivo_em(sha, caminho="index.html"):
    r = git("show", f"{sha}:{caminho}")
    return r.stdout if r.returncode == 0 else None


def verificar(antes, depois, forcado=False):
    """Confere todos os commits do push. Devolve (problemas, ultimo_sha_bom)."""
    problemas = []
    if forcado:
        problemas.append("push forçado no main (histórico reescrito) é proibido")
        return problemas, antes
    if set(antes) == {"0"}:
        return [], depois
    lista = git("rev-list", "--reverse", "--first-parent", f"{antes}..{depois}").stdout.split()
    bom = antes
    for sha in lista:
        msg = git("log", "-1", "--format=%s", sha).stdout
        if "[guarda]" in msg:
            bom = sha
            continue
        mudou = git("diff", "--name-only", f"{sha}^", sha).stdout.split()
        if "index.html" not in mudou:
            bom = sha if not problemas else bom
            continue
        p = checar(arquivo_em(f"{sha}^"), arquivo_em(sha))
        if p:
            problemas += [f"{sha[:7]}: {x}" for x in p]
        elif not problemas:
            bom = sha
    return problemas, bom


if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "checar-arquivo":
        txt = open(sys.argv[2], encoding="utf-8").read()
        no_ar = f'<meta name="rf-versao" content="{sys.argv[3]}">'
        p = checar(no_ar, txt)
        print("OK: pode publicar" if not p else "BLOQUEADO:\n- " + "\n- ".join(p))
        sys.exit(1 if p else 0)
    if len(sys.argv) >= 4 and sys.argv[1] == "verificar":
        p, bom = verificar(sys.argv[2], sys.argv[3], len(sys.argv) > 4 and sys.argv[4] == "true")
        print("BOM=" + bom)
        if p:
            print("PROBLEMAS:\n- " + "\n- ".join(p))
            sys.exit(2)
        print("OK: publicação dentro da regra")
        sys.exit(0)
    print(__doc__)
    sys.exit(64)
