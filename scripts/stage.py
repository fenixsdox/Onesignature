import pathlib,zipfile,shutil,re
root=pathlib.Path('.deps/android')
src=root/'src/main'
assets=src/'assets'
if assets.exists():shutil.rmtree(assets)
assets.mkdir()
with zipfile.ZipFile('.deps/game.zip') as z:
 for name in z.namelist():
  if name=="notices/gdunit.txt":continue
  if name.startswith(('reports/','qa/','ASSET_MANIFEST.','dependencies.lock','GATES.json','TASKS.json','DEPENDENCIES.json','ai/response_schema.json')):continue
  if name.startswith(('addons/','testing/','native/','scripts/','logs/')):continue
  z.extract(name,assets)
assert (assets/'project.binary').is_file()
shutil.copy('.deps/Qwen3-0.6B-Q4_K_M.gguf',assets/'weights.gguf')
for f in (root/'res').glob('values*/godot_project_name_string.xml'):
 f.write_text('<resources><string name="godot_project_name_string">One Signature</string></resources>')
f=src/'AndroidManifest.xml'
s=f.read_text()
if 'game.LocalAI' not in s:
 s=s.replace('</application>','<meta-data android:name="org.godotengine.plugin.v2.LocalAI" android:value="game.LocalAI"/>\n    </application>')
 f.write_text(s)
f=root/'build.gradle'
s=f.read_text()
if "noCompress 'gguf'" not in s:f.write_text(s.replace('aaptOptions {',"aaptOptions {\n            noCompress 'gguf'"))
(src/'java/game').mkdir(exist_ok=True)
shutil.copy('native/LocalAI.kt',src/'java/game')
p=root/'libs/debug/arm64-v8a'
p.mkdir(exist_ok=True)
shutil.copy('.deps/arm/libsignature.so',p)
icon=root/'res/drawable/crest.xml'
icon.parent.mkdir(exist_ok=True)
shutil.copy('native/crest.xml',icon)
f=src/'AndroidManifest.xml'
f.write_text(f.read_text().replace('@mipmap/icon','@drawable/crest'))
