import xml.etree.ElementTree as ET,subprocess,pathlib,hashlib,concurrent.futures,json
cache=pathlib.Path('.deps')
def fetch(pair):
 path,a=pair
 filename=a.findtext('url')
 url='https://dl.google.com/android/repository/'+filename
 dest=cache/filename
 if not dest.exists():subprocess.run(['curl','-fsSL','--retry','2','--max-time','360',url,'-o',str(dest)+'.part'],check=True);pathlib.Path(str(dest)+'.part').rename(dest)
 with dest.open('rb') as f:assert hashlib.file_digest(f,'sha1').hexdigest()==a.findtext('checksum'),filename
 with dest.open('rb') as f:digest=hashlib.file_digest(f,'sha256').hexdigest()
 print(path,filename,digest,flush=True)
 return dict(id=path,url=url,path=filename,sha256=digest,license='android-sdk-license')
jobs={}
for p in ET.parse(cache/'dl.google.com_repository.data').findall('remotePackage'):
 k=p.get('path')
 if k not in ['platforms;android-36','build-tools;36.1.0','ndk;29.0.14206865','platform-tools','cmdline-tools;latest']:continue
 for a in p.findall('archives/archive'):
  if a.findtext('host-os') in [None,'linux'] and 'ext' not in a.findtext('complete/url') and p.find('revision/preview') is None:jobs[k]=a.find('complete')
print(list(jobs),flush=True)
with concurrent.futures.ThreadPoolExecutor(4) as pool:
 json.dump(list(pool.map(fetch,jobs.items())),open(cache/'sdk-cache.json','w'),indent=2)
