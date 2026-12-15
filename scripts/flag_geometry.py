"""Expand flag-icons marker paths for Godot's SVG importer. Run on original 4x3 SVGs."""
from pathlib import Path
p=Path("assets/v3/us.svg")
s=p.read_text()
if '<marker' in s:
 star=s.split('<marker')[1].split('d="m')[1].split('"')[0]
 s=s.split('<marker')[0].replace('640','912')
 for r in range(9):
  for c in range(6-r%2):
   x=364.8*(1+r%2+2*c)/12-14
   y=258.5*(1+r)/10-14
   s+=f'<path fill="#fff" transform="translate({x:.3f} {y:.3f})" d="m{star}"/>\n'
 p.write_text(s+'</svg>\n')
p=Path("assets/v3/cn.svg")
p.write_text(p.read_text().replace('640','720'))
