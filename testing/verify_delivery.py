"""Cross-check the exported pack and both signed artifacts against the current staging tree."""
import hashlib,zipfile,json,os,subprocess
from pathlib import Path
src=Path(".deps/android/src/main/assets")
bt=Path(os.environ["ANDROID_HOME"])/"build-tools/36.1.0"
def sha(b):return hashlib.sha256(b).hexdigest()
certs=set()
for name in ['OneSignature_Import','OneSignature']:
 path=Path("build/"+name+".apk")
 signing=subprocess.check_output([bt/'apksigner','verify','--print-certs',path],text=True)
 certs.add(next(l for l in signing.splitlines() if 'certificate SHA-256' in l))
 subprocess.run([bt/'zipalign','-c','-P','16','4',path],check=True)
 info=subprocess.check_output([bt/'aapt','dump','badging',path],text=True)
 assert "game.onesignature.living" in info and 'android.permission.INTERNET' not in info
 with zipfile.ZipFile(path) as a:
  assert len(a.namelist())==len(set(a.namelist()))
  assert ('assets/weights.gguf' in a.namelist())==(name=="OneSignature")
  files={str(f.relative_to(src)):f for f in src.rglob('*') if f.is_file()}
  assert {s[7:] for s in a.namelist() if s.startswith('assets/') and not s.endswith('weights.gguf')}==files.keys()
  for s,f in files.items():
   assert sha(a.read('assets/'+s))==sha(f.read_bytes()),s
  assert json.loads(a.read("assets/ai/contracts.json"))==json.load(open("ai/contracts.json"))
  print(name,len(files),'assets match packed export. Signature, alignment, package and offline manifest OK')
  for f in sorted(Path('game').glob('*.gd')):
   print(f,sha(f.read_bytes()),sha(a.read('assets/'+str(f)+'c')))
assert len(certs)==1
print('Same certificate',*certs)
