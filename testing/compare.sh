set -eu
source scripts/env.sh
model=.deps/Qwen3-1.7B-Q4_K_M.gguf
if ! [ -f "$model" ];then
 curl --max-time 180 --retry 1 -fsSL 'https://huggingface.co/unsloth/Qwen3-1.7B-GGUF/resolve/d7f544eead698dbd1f15126ef60b45a1e1933222/Qwen3-1.7B-Q4_K_M.gguf' -o "$model.part"
 mv "$model.part" "$model"
fi
echo "b139949c5bd74937ad8ed8c8cf3d9ffb1e99c866c823204dc42c0d91fa181897  $model" |sha256sum -c -
python3 - <<'PY'
import os,json,subprocess
rows=[json.loads(l) for l in open('qa/after.log') if l.startswith('["')]
assert len(rows)==4
for tag in ['0.6','1.7']:
 args=['.deps/analyze','.deps/Qwen3-'+tag+'B-Q4_K_M.gguf','4']
 with open('qa/compare-'+tag+'.log','w') as f,open('.deps/compare-'+tag+'.err','w') as err:
  proc=subprocess.Popen(args,stdin=subprocess.PIPE,stdout=f,stderr=err,text=True)
  proc.stdin.write(''.join(ctx+'\t'+g+'\n' for sys,ctx,g in rows))
  proc.stdin.close()
  pid,rc,ru=os.wait4(proc.pid,0)
  assert rc==0
  proc.returncode=0
  print('peak RSS KiB',ru.ru_maxrss,file=f)
PY
