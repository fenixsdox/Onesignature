from pathlib import Path
import hashlib,zipfile,subprocess,os
apk=Path('build/OneSignature.apk')
bt=Path(os.environ['ANDROID_HOME'])/'build-tools/36.1.0'
with zipfile.ZipFile(apk) as z:
 names=z.namelist()
 assert {n.split('/')[1] for n in names if n.startswith('lib/')}=={'arm64-v8a'}
 assert all(n in names for n in ['lib/arm64-v8a/libsignature.so','lib/arm64-v8a/libgodot_android.so','assets/project.binary','assets/weights.gguf','assets/ai/actions.gbnf','assets/ai/SYSTEM_PROMPT.txt'])
 assert not any(n.startswith(('assets/addons/','assets/reports/','assets/qa/','assets/ASSET_MANIFEST.','assets/testing/','assets/.deps/','assets/scripts/','assets/native/')) for n in names)
 assert not any('gdunit' in n.lower() for n in names)
 with z.open('assets/weights.gguf') as f:assert hashlib.file_digest(f,'sha256').hexdigest()=='ac2d97712095a558e31573f62f466a3f9d93990898b0ec79d7c974c1780d524a'
 assert z.getinfo('assets/weights.gguf').compress_type==0
 for n in names:
  if n.startswith('lib/'):print(n,z.getinfo(n).file_size)
 print('APK bytes',apk.stat().st_size)
 print('Packaged GGUF matches LFS. No development directories.')
 assert any(b'Lgame/LocalAI;' in z.read(n) for n in names if n.endswith('.dex'))
xml=subprocess.check_output([bt/'aapt','dump','xmltree',apk,'AndroidManifest.xml'],text=True)
assert 'org.godotengine.plugin.v2.LocalAI' in xml and 'android.permission.INTERNET' not in xml
print('Plugin registered, class included, INTERNET absent.')
