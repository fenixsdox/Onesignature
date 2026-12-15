from pathlib import Path
import csv,hashlib
trees={'book_encyclopedia_set_01':('Книги','John Malcolm'),'desk_lamp_arm_01':('Лампа','Yann Kervran, Kuutti Siitonen'),'mantel_clock_01':('Часы','Yann Kervran, Rico Cilliers'),'modern_arm_chair_01':('Кресло','Vibrant Nordic'),'wooden_bookshelf_worn':('Стеллаж','Ulan Cabanilla')}
poly={'alternate':('Стол','Quaternius','V86Go2rlnq'),'pen':('Перо','scaranto','mvIEvKJnmZ'),'land':('Проводной телефон','dook','YxfMuchpUF'),'mobile':('Смартфон','smallbigsquare','4DRZmTs3jq'),'folder':('Папка','reyshapes','emdPCRNhTX'),'globe':('Глобус','CreativeTrio','Y4Dof9b2p5'),'mug':('Кружка','Kenney','fis2ugeLbn')}
tris={l.split()[0]:int(l.split()[1]) for l in open('qa/import.log') if ' [P:' in l}
with open('ASSET_MANIFEST.csv','w',encoding='utf-8-sig',newline='') as f:
 out=csv.writer(f,lineterminator='\n')
 out.writerow('id,role,url,author,license,version,sha256,path,triangles,textures,decision,bytes'.split(','))
 for p in sorted(Path('assets').rglob('*')):
  if not p.is_file() or p.suffix in ['.import','.uid','.json']:continue
  name=p.stem
  base=next((k for k in [*trees,*poly] if name==k or name.startswith(k+'_')),name)
  lic='CC0 1.0'
  textures=''
  decision='используется'
  if base in trees:
   role,author=trees[base]
   url='https://polyhaven.com/a/'+base
   textures='JPEG 1K, textures/'+base+'*'
   if base=='desk_lamp_arm_01':decision='зелёный материал корпуса заменяет исходный PBR'
  elif name=='visitor' or name.startswith('portrait'):
   role,author,url='Посетители и портреты','Quaternius','https://poly.pizza/m/JFrLIKqvCH'
   decision='Business Man. Три клипа, смена цветов, портреты отрисованы в Godot'
  elif base in poly:
   role,author,code=poly[base]
   url='https://poly.pizza/m/'+code
   if base=='land':lic='CC BY 3.0'
   if base in ['land','pen','folder']:decision='тонировка, поворот и масштаб'
   if base in ['globe','mobile']:textures='палитра PNG'
  elif base in ['Hand_low_R','grip']:
   url='https://github.com/GodotVR/godot-xr-tools/tree/master/addons/godot-xr-tools/hands'
   role='Правая кисть' if base!='grip' else 'Поза Grip 1'
   author='DigitalN8m4r3 / Miodrag Sejic' if base!='grip' else 'Godot XR Tools contributors'
   if base=='grip':lic='MIT'
  elif name.startswith('Wood049'):
   role,author,url='Дерево','ambientCG / Lennart Demes','https://ambientcg.com/view?id=Wood049'
   textures='Color 1K'
  elif name=='computerScreen':role,author,url='Монитор','Kenney','https://opengameart.org/content/furniture-kit'
  elif name.startswith('press_'):
   role,author,url,lic='Фото для прессы','One Signature','res://testing/plates.gd','Project + CC0 + CC BY 3.0 dook if visible'
   textures='PNG 640x456'
  elif p.suffix=='.ttf':
   role,author,url,lic='Шрифт',name+' contributors','https://github.com/google/fonts/tree/main/ofl/'+name.lower(),'SIL OFL 1.1'
  elif p.suffix=='.wav':
   role,author,url,lic='Звук','One Signature','res://scripts/audio.py','Project V2'
  elif name in ['de','ru','us','cn']:
   role,author,url,lic='Флаг','lipis et al.','https://github.com/lipis/flag-icons/blob/main/flags/4x3/'+name+'.svg','MIT'
   if name in ["us","cn"]:decision="Адаптация полотна, SVG-маркеры США развёрнуты в 50 контуров"
  elif p.suffix=='.svg':
   role,author,url,lic='Иконка','Lucide contributors','https://github.com/lucide-icons/lucide/blob/main/icons/'+name+'.svg','ISC + MIT'
   if name in ['newspaper','pen','phone','chart-column']:decision='резерв'
  else:raise ValueError(p)
  out.writerow([p.name,role,url,author,lic,'V4' if name=='visitor' or name.startswith('portrait') else 'V3 snapshot / exact SHA',hashlib.sha256(p.read_bytes()).hexdigest(),p,tris.get(p.name,''),textures,decision,p.stat().st_size])
