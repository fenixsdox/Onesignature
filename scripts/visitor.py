"""Trim the CC0 Business Man to office motion clips, preserving meshes and skinning."""
import json,struct,hashlib
from pathlib import Path
src=Path(".deps/visitor.glb")
data=src.read_bytes()
u=lambda v:struct.pack('<I',v)
n=struct.unpack_from('<I',data,12)[0]
doc=json.loads(data[20:20+n])
binary=data[28+n:]
doc['animations']=[a for a in doc['animations'] if a['name'].split('|')[-1] in ('Idle_Neutral','Wave','Interact')]
for a in doc['animations']:a['name']=a['name'].split('|')[-1]
aa=[]
for m in doc['meshes']:
 for p in m['primitives']:
  aa.extend([(p,'indices')]+[(p['attributes'],k) for k in p['attributes']])
aa.extend((skin,'inverseBindMatrices') for skin in doc['skins'])
aa.extend((s,k) for a in doc['animations'] for s in a['samplers'] for k in ['input','output'])
idx=sorted(set(o[k] for o,k in aa))
for o,k in aa:o[k]=idx.index(o[k])
doc['accessors']=[doc['accessors'][i] for i in idx]
views=sorted(set(o['bufferView'] for o in doc['accessors']))
for o in doc['accessors']:o['bufferView']=views.index(o['bufferView'])
doc['bufferViews']=[doc['bufferViews'][i] for i in views]
buf=bytearray()
for v in doc['bufferViews']:
 off=v.get('byteOffset',0)
 v['byteOffset']=len(buf)
 buf.extend(binary[off:off+v['byteLength']])
 buf.extend(bytes(-len(buf)%4))
doc['buffers'][0]['byteLength']=len(buf)
meta=json.dumps(doc,separators=(',',':')).encode()
meta+=b' '*(-len(meta)%4)
out=data[:8]+u(28+len(meta)+len(buf))+u(len(meta))+b'JSON'+meta+u(len(buf))+b'BIN\0'+buf
Path("assets/v3/visitor.glb").write_bytes(out)
print(len(out),hashlib.sha256(data).hexdigest(),hashlib.sha256(out).hexdigest())
