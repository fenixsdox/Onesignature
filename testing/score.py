"""Stage A only. Never equate lexical preservation with correct policy analysis."""
from pathlib import Path
import collections,json,re,statistics,math
base=Path('qa/world')
def norm(s):return re.findall(r'\w+',s.casefold())
def q(x,p):return sorted(x)[math.ceil(len(x)*p)-1]
cases=list(map(json.loads,open('testing/world.jsonl')))
for v in ['1.7','0.6']:
 lines=(base/(v+'.jsonl')).read_text().splitlines()
 if len(lines)!=300:print(v,'pending',len(lines));continue
 for split in ['sealed','dev']:
  print('Model',v,split,'N | schema | verbatim | desired status* | status counts')
  total=collections.defaultdict(collections.Counter)
  for c,row in zip(cases,lines):
   if c['split']!=split:continue
   g=c['group']; d=total[g];d['n']+=1
   try:a=json.loads(row)
   except ValueError:continue
   if set(a)!=set(['meaning','status']) or not isinstance(a['meaning'],str) or not 1<=len(a['meaning'])<=220 or a['status'] not in ['valid','unusual','unclear','impossible','invalid']:continue
   d['schema']+=1
   d[a['status']]+=1
   if norm(a['meaning'])==norm(c['text']):d['copy']+=1
   goal={'ambiguous':['unclear'],'noise':['invalid'],'impossible':['impossible'],'reference':[],'conflict':[]}.get(g,['valid','unusual'])
   if a['status'] in goal:d['status']+=1
  for g,d in sorted(total.items()):print(g,d['n'],d['schema'],d['copy'],d['status'] if g not in ['conflict','reference'] else '-',dict((k,d[k]) for k in ['valid','unusual','unclear','impossible','invalid'] if d[k]))
print('* raw batch without IDs or pre-validation. Status is not semantic accuracy.')
for path in ['unusual.log','chain-final.log','final-sample.log','units.log','retest.log','unusual-final.log']:
 if not (base/path).exists():continue
 s=(base/path).read_text().splitlines()
 cases=[json.loads(l[7:]) for l in s if l.startswith('RESULT [')]
 print(path,'finished',len(cases))
 if cases:
  t=[c[2]/1000 for c in cases]
  print('review',sum(c[1]=='review' for c in cases),'p50',q(t,.5),'p95',q(t,.95))
  for law,st,ms,d in cases:print(law,st,ms,d.get('B',{}).get('metric','-'))
 traces=[json.loads(l[6:]) for l in s if l.startswith('TRACE ')]
 for k in 'ABCEF':
  subset=[x for x in traces if x['stage']==k]
  if subset:print(k,'attempts',len(subset),'validated',sum(not x['error'] for x in subset),'retries',sum(x['retry'] for x in subset))
