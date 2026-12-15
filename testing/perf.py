"""Measure four-thread, single-worker decoding on the actual native CLI, including cold process time."""
import json,subprocess,resource,statistics,math,re,time
from pathlib import Path
out=Path('qa/world')
spec=json.load(open('ai/contracts.json'))['A']
with open('.deps/perf.err','w') as err,open(out/'timing.jsonl','w') as f:
 begin=time.monotonic()
 proc=subprocess.Popen(['.deps/analyze','.deps/Qwen3-1.7B-Q4_K_M.gguf','4'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=err,text=True)
 for law in ['Содержать общественные сады за счёт города','Обновить городской водопровод','Установить налог 15%','Снизить налог на 2 процентных пункта','Предоставить школьникам бесплатный доступ к обсерваториям','Отказаться от закупки одноразовой посуды']:
  payload=json.dumps(dict(country="RU",law=law),ensure_ascii=False,separators=(',',':'))
  print(payload,spec['grammar'].replace('\n','~'),spec['system'],file=proc.stdin,sep='\t',flush=True)
  wall,y=proc.stdout.readline().strip().split('\t',1)
  print(json.dumps(dict(context=payload,elapsed=float(wall),response=y),ensure_ascii=False),file=f,flush=True)
 proc.stdin.close()
 assert proc.wait()==0
 print("n=6 wall",round(time.monotonic()-begin,3),"RSS KiB",resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss)
raw=Path('.deps/perf.err').read_text()
perf=[list(map(float,x.split()[1:])) for x in raw.splitlines() if x.startswith('PERF ')]
assert len(perf)==6
i=raw.rfind('{%- if tools')
if i<0:i=raw.find('{%')
(out/'template.txt').write_text(raw[i:raw.find('PERF ')])
for row in perf:print('input/output/TTFT/total',*row)
for label,vals in [('TTFT',[p[2] for p in perf]),('total',[p[3] for p in perf]),('decode tok/s',[(p[1]-1)/(p[3]-p[2]) for p in perf])]:
 print(label,'p50',round(statistics.median(vals),3),'p95',round(sorted(vals)[math.ceil(.95*len(vals))-1],3))
