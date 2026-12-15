from pathlib import Path
import hashlib,struct,json,html
from PIL import Image,ImageChops,ImageStat
P=Path('qa/screenshots')
versions={'v2':'0633ceb','a':'a0b2e82 + WIP A','b':'a0b2e82 + WIP B','c':'a0b2e82 + WIP C','d':'a0b2e82 + WIP D','rc':'c189193','rc-wide':'c189193'}
manifest=[]
for v,rev in versions.items():
 for f in sorted((P/v).glob('*.png')):
  w,h=struct.unpack('>II',f.read_bytes()[16:24])
  manifest.append(dict(file=str(f),state=f.stem,scene='main.tscn',commit=rev,size=[w,h],method='Godot Viewport after frame_post_draw / Xvfb Mesa',sha256=hashlib.sha256(f.read_bytes()).hexdigest()))
for v in ['rc','rc-wide']:
 records=[r for r in manifest if '/'+v+'/' in r['file']]
 assert len(records)==30 and all(r['size']==[1280 if v=='rc' else 1600,720] for r in records)
 s=(P/v/'log').read_text()
 assert 'ERROR' not in s and s.count(' true')>=9 and 'end ending' in s
 for r in records:
  assert max(ImageStat.Stat(Image.open(r['file']).convert('RGB')).stddev)>12
(P/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
def diff(a,b):
 d=ImageChops.difference(Image.open(P/(a+'.png')).convert('RGB'),Image.open(P/(b+'.png')).convert('RGB'))
 result=sum(ImageStat.Stat(d).mean)/3
 print(a,b,'MAE RGB',round(result,3))
 return result
for v in ['rc','rc-wide']:
 for a,b in [('menu','country'),('desk','decree'),('draft','analysis'),('analysis','review'),('review','result'),('truth','whats')]:assert diff(v+'/'+a,v+'/'+b)>1
for f in ['menu','desk','whats','truth','herter','computer']:diff('b/'+f,'rc/'+f)
print('60 images checked')
