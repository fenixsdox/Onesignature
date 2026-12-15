"""Fetch reviewed, pinned dependencies only; no execution of downloaded code."""
import hashlib,json,pathlib,re,subprocess,urllib.parse
root=pathlib.Path(__file__).resolve().parents[1]
lock=json.loads((root/'dependencies.lock.json').read_text())
cache=root/'.deps'; cache.mkdir(exist_ok=True)
def urlcheck(url):
    u=urllib.parse.urlparse(url)
    if u.scheme!='https' or u.hostname not in {'github.com','huggingface.co','dl.google.com','downloads.godotengine.org'}: raise ValueError(url)
def digest(p):
    with p.open('rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()
for d in lock.get('downloads',[]):
    urlcheck(d['url']); sha=d['sha256']; assert re.fullmatch('[a-f0-9]{64}',sha)
    p=(cache/d['path']).resolve(); assert p.is_relative_to(cache.resolve()); p.parent.mkdir(parents=True,exist_ok=True)
    if p.exists() and digest(p)==sha: continue
    tmp=p.with_suffix(p.suffix+'.part')
    subprocess.run(['curl','--fail','--location','--proto','=https','--proto-redir','=https','--retry','2','-o',str(tmp),d['url']],check=True)
    if digest(tmp)!=sha: tmp.unlink(); raise ValueError('checksum mismatch '+d['id'])
    if p.suffix=='.gguf':
        with tmp.open('rb') as f: assert f.read(4)==b'GGUF'
    tmp.replace(p)
for d in lock.get('repositories',[]):
    urlcheck(d['url']); assert re.fullmatch('[a-f0-9]{40}',d['commit']); assert re.fullmatch('[a-zA-Z0-9_.-]+',d['id']) and d['id'] not in {'.','..'}
    p=cache/d['id']
    if not p.exists(): subprocess.run(['git','clone','--no-checkout',d['url'],str(p)],check=True)
    assert subprocess.check_output(['git','-C',str(p),'remote','get-url','origin'],text=True).strip()==d['url']
    subprocess.run(['git','-C',str(p),'fetch','origin',d['commit']],check=True)
    subprocess.run(['git','-C',str(p),'checkout','--detach',d['commit']],check=True)
