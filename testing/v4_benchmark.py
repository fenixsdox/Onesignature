"""Measure standalone host inference on inputs captured in V4. This is not a device benchmark."""
import subprocess,json,resource,re
from pathlib import Path
conf=json.loads(Path('ai/contracts.json').read_text())
data=[]
for line in Path('qa/v4/live.log').read_text().splitlines():
 if not line.startswith("TRACE "):continue
 row=json.loads(line[6:])
 stage=row["stage"]
 k=conf[stage]
 data.append((stage,row["input"]+"\t"+k["grammar"].replace("\n","~")+"\t"+k["system"]))
run=subprocess.run(['.deps/analyze','.deps/Qwen3-1.7B-Q4_K_M.gguf','4'],input='\n'.join(x[1] for x in data)+'\n',text=True,capture_output=True,check=True)
perf=[x.split()[1:] for x in run.stderr.splitlines() if x.startswith('PERF ')]
for (stage,_),line,(context,n,ttft,ms) in zip(data,run.stdout.splitlines(),perf,strict=True):
 print(stage,'input',context,'tokens',n,'TTFT_seconds',ttft,'compute_s',ms,'t/s',round((int(n)-1)/(float(ms)-float(ttft)),2),'wall_s + raw',line)
print('Host peak RSS KiB',resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss)
