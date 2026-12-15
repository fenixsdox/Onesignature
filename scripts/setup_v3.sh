#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .deps logs qa reports
touch qa/.gdignore reports/.gdignore
touch .deps/.gdignore
if [ ! -x .deps/analyze ] || [ ! -f .deps/arm/libsignature.so ] || [ ! -f .deps/Qwen3-1.7B-Q4_K_M.gguf ]; then
 python3 scripts/setup.py
 bash scripts/android_setup.sh
fi
if [[ native/inference.cpp -nt .deps/analyze ]];then bash scripts/host.sh;fi
if [[ native/inference.cpp -nt .deps/arm/libsignature.so ]];then bash scripts/arm.sh;fi
if [ -n "${SSL_CERT_FILE:-}" ] && [ -n "${HTTPS_PROXY:-}" ];then
 cp .deps/jdk/lib/security/cacerts .deps/certs
 chmod u+w .deps/certs
 python3 - <<'PY'
import os,subprocess
for i,b in enumerate(open(os.environ['SSL_CERT_FILE']).read().split('-----BEGIN CERTIFICATE-----')[1:]):
 cert=('-----BEGIN CERTIFICATE-----'+b).encode()
 if b'OpenAI' in subprocess.check_output(['openssl','x509','-noout','-subject'],input=cert):
  subprocess.run(['.deps/jdk/bin/keytool','-importcert','-noprompt','-keystore','.deps/certs','-storepass','changeit','-alias','session'+str(i)],input=cert,check=True)
PY
fi
if [ ! -f addons/gdUnit4/plugin.cfg ];then tar xf .deps/godot-gdunit-labs.tgz --strip-components=1 --wildcards "*/addons/gdUnit4/*"; fi
if [ ! -f ~/.local/share/godot/export_templates/4.7.2.stable/android_source.zip ];then
 mkdir -p ~/.local/share/godot/export_templates/4.7.2.stable
 unzip -joq .deps/templates.tpz "templates/android*" -d ~/.local/share/godot/export_templates/4.7.2.stable
fi
export PATH="$PWD/.deps:$PATH"
if ! command -v Xvfb;then
 curl -fsSL 'https://deb.debian.org/debian/pool/main/x/xorg-server/xvfb_21.1.16-1.3+deb13u4_amd64.deb' -o .deps/x.deb
 echo '893d87bf159b6de077a929fc796a73c39f837d45310b2076e3eeebebb80552b6  .deps/x.deb' | sha256sum -c -
 dpkg-deb -x .deps/x.deb .deps/x
 cp .deps/x/usr/bin/{Xvfb,xvfb-run} .deps/
fi
source scripts/env.sh
godot --headless --import
