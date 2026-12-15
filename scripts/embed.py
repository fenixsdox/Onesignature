"""Repack the unsigned payload with the unchanged GGUF, then zipalign + sign outside Gradle."""
import hashlib,sys,zipfile,shutil,re,json
from pathlib import Path
spec=json.load(open("MODEL_MANIFEST.json"))
model=Path(".deps/Qwen3-1.7B-Q4_K_M.gguf")
with model.open('rb') as f:assert hashlib.file_digest(f,'sha256').hexdigest()==spec['sha256']
with zipfile.ZipFile(sys.argv[1]) as src,zipfile.ZipFile(sys.argv[2],"w") as dst:
 for entry in src.infolist():
  if re.fullmatch(r'META-INF/(MANIFEST\.MF|[^/]+\.(?:SF|RSA|DSA|EC))',entry.filename,re.I):continue
  assert entry.filename!='assets/weights.gguf'
  data=src.read(entry)
  entry.extra=b''
  dst.writestr(entry,data)
 dst.write(model,"assets/weights.gguf",compress_type=zipfile.ZIP_STORED)
