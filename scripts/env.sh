export DEPS="$PWD/.deps" JAVA_HOME="$PWD/.deps/jdk" ANDROID_HOME="$PWD/.deps/sdk"
export PYTHONPATH="$DEPS/pip:${PYTHONPATH:-}" PATH="$DEPS:$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$DEPS/pip/bin:$PATH"
if [[ -n "${HTTPS_PROXY:-}" && -f "$DEPS/certs" ]]; then
 export GRADLE_OPTS="$(python3 -c 'import urllib.parse,os; u=urllib.parse.urlparse(os.environ["HTTPS_PROXY"]);print("-Dhttps.proxyHost=%s -Dhttps.proxyPort=%s"%(u.hostname,u.port))') -Djavax.net.ssl.trustStore=$DEPS/certs -Dorg.gradle.workers.max=4 -Dorg.gradle.internal.http.connectionTimeout=120000 -Dorg.gradle.internal.http.socketTimeout=120000"
fi
