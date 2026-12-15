from pathlib import Path
from PIL import Image,ImageChops,ImageStat
import hashlib,json
root=Path("qa/screenshots/final")
files=sorted(root.glob('*.png'))
assert len(files)==32
stats={}
for p in files:
 with Image.open(p) as im:
  img=im.convert('RGB')
  assert img.size==(1600,720)
  lum=ImageStat.Stat(img.convert('L'))
  assert lum.stddev[0]>12,p
  stats[p.name]=[hashlib.sha256(p.read_bytes()).hexdigest(),round(lum.mean[0],2),round(lum.stddev[0],2)]
log=(root/'log').read_text()
assert log.count("TAP ")==9 and log.count(" true")>=9
assert 'FAIL TAP' not in log and 'SCRIPT ERROR' not in log
for page in ['review review','sign signing','result result','end ending']:assert page in log
print('Nonblank',len(files),'screens, 9 taps, preview through receipt, ending')
for first,second in [('draft','analysis'),('analysis','review'),('review','result'),('truth','whats')]:
 a,b=[Image.open(root/(k+'.png')).convert('RGB') for k in (first,second)]
 diff=ImageStat.Stat(ImageChops.difference(a,b)).mean
 assert sum(diff)/3>2
 print(first,second,'mean absolute RGB delta',round(sum(diff)/3,2))
a,b=[Image.open('qa/screenshots/'+key+'/menu.png').convert('RGB') for key in ('world','packed')]
assert a.size==b.size
a=a.crop((0,0,500,720));b=b.crop((0,0,500,720))
print('1280x720 menu left 500px mean absolute RGB delta',round(sum(ImageStat.Stat(ImageChops.difference(a,b)).mean)/3,3))
Path('qa/world/frames.json').write_text(json.dumps(stats,indent=2))
