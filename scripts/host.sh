set -eu
source scripts/env.sh
cmake -G Ninja -S .deps/ggml-org -B .deps/host -DCMAKE_BUILD_TYPE=Release -DGGML_NATIVE=OFF -DGGML_OPENMP=OFF -DBUILD_SHARED_LIBS=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_TOOLS=OFF -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_SERVER=OFF -DLLAMA_BUILD_COMMON=OFF
cmake --build .deps/host --target llama -j5
g++ -std=c++17 -O2 native/inference.cpp -I.deps/ggml-org/include -I.deps/ggml-org/ggml/include .deps/host/src/libllama.a -Wl,--start-group .deps/host/ggml/src/*.a -Wl,--end-group -pthread -ldl -o .deps/analyze
