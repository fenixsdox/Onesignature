#!/usr/bin/env bash
set -euo pipefail
source scripts/env.sh
tail -1 scripts/host.sh|sed 's@native/inference.cpp@testing/batch.cpp@;s@.deps/analyze@.deps/batch@'|bash
python3 testing/v4_corpus.py
sha256sum -c qa/v4/holdout.sha256
.deps/batch .deps/Qwen3-1.7B-Q4_K_M.gguf <.deps/v4.in >qa/v4/A.jsonl 2>.deps/v4batch.err
godot --headless -s testing/v4_score.gd >qa/v4/score.log
