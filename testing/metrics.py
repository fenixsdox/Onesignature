import json,collections,math,pathlib
def stats(label,rows):
 supported=[r for r in rows if r['expected'][0] not in ('split','unsupported','clarify')]
 blocked=[r for r in rows if r not in supported]
 live=[r for r in rows if r['raw']]
 times=sorted(r['ms'] for r in live)
 ans=[r[k] for r in live for k in ('raw','retry') if r[k]]
 def count(rs):return sum(r['exact'] for r in rs)
 return dict(n=len(rows),groups=collections.Counter(r['group'] for r in rows),supported=len(supported),first=sum(r['exact'] and not r['retry'] for r in supported),after=count(supported),refused=[r['text'] for r in supported if not r['changed']],blocked=len(blocked),safe=sum(not r['changed'] for r in blocked),exact_status=count(blocked),wrong_commit=sum(r['changed'] and (not r['exact'] or r['revision_delta']!=1) for r in rows),valid_JSON=sum(isinstance(json.loads(s),str) for s in ans),responses=len(ans),real_requests=len(live),retries=sum(bool(r['retry']) for r in live),p50_ms=times[math.ceil(.5*len(times))-1],p95_ms=times[math.ceil(.95*len(times))-1])
data={k:list(map(json.loads,open('qa/final-'+k+'.jsonl'))) for k in ('dev','holdout')}
assert len(data['dev'])==210 and len(data['holdout'])==90
data['all']=sum(data.values(),[])
assert len(set(i['text'] for i in data['all']))==300
data["challenge"]=list(map(json.loads,open("qa/final-challenge.jsonl")))
assert len(data["challenge"])==90
assert all(r["changed"]==r["single_transaction"] and r["state_same"]!=r["changed"] for r in data["all"]+data["challenge"])
print(json.dumps({k:stats(k,v) for k,v in data.items()},indent=2,ensure_ascii=False))
