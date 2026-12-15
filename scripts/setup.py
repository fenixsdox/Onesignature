import hashlib,os,subprocess,pathlib,shutil,json
root=pathlib.Path(__file__).resolve().parents[1]
os.chdir(root)
cache=root/'.deps'
cache.mkdir(exist_ok=True)
(cache/'.gdignore').touch()
host=json.loads((root/'dependencies.lock.json').read_text())['host']
def checksum(path):
 with open(path,'rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
editor=shutil.which('godot')
if not editor or checksum(editor)!=host['sha256']:
 archive=cache/'editor.zip'
 if not archive.exists() or checksum(archive)!=host['zip_sha256']:
  subprocess.run(['curl','-fsSL','--proto','=https','--proto-redir','=https',host['url'],'-o',archive],check=True)
 assert checksum(archive)==host['zip_sha256']
 subprocess.run(['unzip','-oq',archive,'-d',cache],check=True)
 exe=cache/'Godot_v4.7.2-stable_linux.x86_64'
 assert checksum(exe)==host['sha256']
 exe.rename(cache/'godot')
subprocess.run(['python3','scripts/fetch_core.py'],check=True)
subprocess.run(['python3','-m','pip','install','--target',str(cache/'pip'),'cmake==3.31.6','ninja==1.11.1.4'],check=True)
for name in ['ggml-org','godot-gdunit-labs','jdk']:
 dest=cache/name
 dest.mkdir(exist_ok=True)
 subprocess.run(['tar','xf',cache/(name+'.tgz'),'--strip-components=1','-C',dest],check=True)
shutil.copytree(cache/'godot-gdunit-labs/addons','addons',dirs_exist_ok=True)
templates=pathlib.Path.home()/'.local/share/godot/export_templates/4.7.2.stable'
templates.mkdir(parents=True,exist_ok=True)
subprocess.run(['unzip','-joq',cache/'templates.tpz','templates/android*','-d',templates],check=True)
