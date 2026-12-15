set -eu
source scripts/env.sh
tail -1 scripts/host.sh|sed 's@native/inference.cpp@testing/batch.cpp@;s@.deps/analyze@.deps/batch@'|bash
python3 - <<'PY' >.deps/batch.in
import json
a=json.load(open('ai/contracts.json'))['A']
print(a['system']);print(a['grammar'].replace('\n','~'))
for row in map(json.loads,open('testing/world.jsonl')):
 print(json.dumps({'country':row['country'],'law':row['text']},ensure_ascii=False,separators=(',',':')))
PY
for v in 1.7 0.6;do
 .deps/batch .deps/Qwen3-${v}B-Q4_K_M.gguf <.deps/batch.in >qa/world/$v.jsonl 2>.deps/$v.err
done
