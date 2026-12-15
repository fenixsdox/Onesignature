import json,pathlib,struct,xml.etree.ElementTree as ET
root=pathlib.Path(__file__).resolve().parents[1]
for folder in [root,root/'assets',root/'ai',root/'testing',root/'simulation',root/'design']:
 for p in (folder.glob('*.json') if folder==root else folder.rglob('*.json')): json.loads(p.read_text())
for p in (root/'assets').rglob('*.svg'): ET.parse(p)
for p in (root/'assets').rglob('*.glb'):
 b=p.read_bytes()
 assert struct.unpack('<4sII',b[:12])==(b'glTF',2,len(b)),p
print('Specification syntax and GLB headers OK; not an engine import test.')
