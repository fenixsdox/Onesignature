from pathlib import Path
import zipfile,subprocess,hashlib,sys
sha=sys.argv[1]
def write(name,data):
 with zipfile.ZipFile('../'+name,'w',zipfile.ZIP_DEFLATED) as z:
  for path in data:
   if path.is_file():z.write(path,path.as_posix())
  z.writestr('GITHUB_COMMIT.txt','https://github.com/fenixsdox/Onesignature/commit/'+sha+'\n')
 with zipfile.ZipFile('../'+name) as z:
  assert not z.testzip()
  assert not any(n.endswith(('.apk','.gguf','.keystore','.jks')) for n in z.namelist())
  print(name,len(z.namelist()),Path('../'+name).stat().st_size)
tracked=[Path(p) for p in subprocess.check_output(['git','ls-files','-z']).decode().split(chr(0)) if p]
write('OneSignature_AI_3.1_Source.zip',tracked)
qa=[p for p in tracked if p.as_posix().startswith(('qa/world/','testing/','ai/')) or p.name in ['AI_RECONSTRUCTION.md','AI_ARCHITECTURE.md','DEVICE_CHECKLIST.md','BUILD_RU.md','TEST_REPORT.md','MODEL_MANIFEST.json','GATES.json','dependencies.lock.json']]
for d in ['world','worldwide','final','packed']:qa.extend(Path('qa/screenshots',d).glob('*'))
write('OneSignature_AI_3.1_QA.zip',qa)
