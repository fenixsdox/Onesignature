set -eu
source scripts/env.sh
export XDG_DATA_HOME=$(mktemp -d)
godot --headless -s testing/critical.gd -- --test-output >qa/after.log
python3 - <<'PY' >.deps/input4
import json
for l in open('qa/after.log'):
 if l.startswith('["'):
  _,ctx,g=json.loads(l)
  print(ctx+'\t'+g.replace('\n','~'))
PY
for seed in 42 17 731;do
 sed "s/init_dist(42)/init_dist($seed)/" native/inference.cpp > .deps/test.cpp
 tail -1 scripts/host.sh|sed 's@native/inference.cpp@.deps/test.cpp@;s@.deps/analyze@.deps/direct@' |bash
 .deps/direct .deps/Qwen3-0.6B-Q4_K_M.gguf 4 <.deps/input4 >qa/direct-$seed.log
done
