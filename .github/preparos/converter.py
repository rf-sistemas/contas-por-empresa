import os, json, base64, subprocess, tempfile, urllib.request, pathlib, sys
FN = 'https://btbxqbozmrbbhjjpajbv.supabase.co/functions/v1/preparos-pdf'
def oidc():
    u = os.environ['ACTIONS_ID_TOKEN_REQUEST_URL'] + '&audience=mr-preparos'
    r = urllib.request.Request(u, headers={'Authorization': 'Bearer ' + os.environ['ACTIONS_ID_TOKEN_REQUEST_TOKEN']})
    return json.load(urllib.request.urlopen(r))['value']
def chamar(corpo):
    r = urllib.request.Request(FN, data=json.dumps(corpo).encode(), headers={'Authorization': 'Bearer ' + oidc(), 'Content-Type': 'application/json'})
    try: return json.load(urllib.request.urlopen(r, timeout=120))
    except urllib.error.HTTPError as e: return {'erro': str(e.code)}
lst = chamar({'acao': 'lista'})
if 'erro' in lst: print('lista falhou:', lst['erro']); sys.exit(1)
itens = lst['itens']; print('para converter:', len(itens))
ok = falha = 0
for n, it in enumerate(itens, 1):
    with tempfile.TemporaryDirectory() as d:
        ext = pathlib.Path(it['arquivo']).suffix.lower() or '.docx'
        src = os.path.join(d, 'doc' + ext)
        try:
            urllib.request.urlretrieve(it['url'], src)
            subprocess.run(['soffice', '--headless', '--convert-to', 'pdf', '--outdir', d, src], check=True, capture_output=True, timeout=120)
            pdf = open(os.path.join(d, 'doc.pdf'), 'rb').read()
            r = chamar({'acao': 'subir', 'id': it['id'], 'pdf': base64.b64encode(pdf).decode()})
            if r.get('ok'): ok += 1
            else: falha += 1; print('item', n, 'falhou:', r.get('erro'))
        except Exception as e:
            falha += 1; print('item', n, 'falhou:', type(e).__name__)
print('convertidos:', ok, 'falhas:', falha)
