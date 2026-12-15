"""Portable, self-contained, UTF-8 test report with authentic Godot captures."""
import re,sys,base64,io
from pathlib import Path
from html import escape
from PIL import Image
sha=sys.argv[1]
def frame(name,caption):
 im=Image.open('qa/screenshots/'+name+'.png').convert('RGB')
 b=io.BytesIO()
 im.save(b,format='JPEG',quality=90,optimize=True)
 return '<figure><img alt="'+escape(caption)+'" src="data:image/jpeg;base64,'+base64.b64encode(b.getvalue()).decode()+'"><figcaption>'+escape(caption)+'</figcaption></figure>'
out=['''<!doctype html><html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>One Signature · Проверка сборки 3.1</title><style>
*{box-sizing:border-box}body{margin:0;color:#173733;background:#f6f1e4;font:17px/1.58 system-ui,sans-serif;overflow-wrap:anywhere}
header{background:#102e2a;color:#fff4d8;border-bottom:5px solid #bc9042;padding:44px 0}
main,header>div{max-width:970px;margin:auto;padding:0 5%}
h1,h2,h3{font-family:Georgia,serif;line-height:1.14;font-weight:normal}
h1{font-size:clamp(34px,6vw,68px);margin:18px 0}h2{font-size:32px;margin:2em 0 .45em;border-top:1px solid #a49168;padding-top:20px}h3{font-size:25px;margin-top:1.6em}
header b,header a{color:#ebc679}header b{font-size:13px;letter-spacing:.13em}nav{margin:1em 0;display:flex;gap:14px;flex-wrap:wrap}
img{display:block;width:100%;height:auto}figure{padding:0;margin:20px 0}figcaption{font-size:14px;margin:7px 0;color:#45655f}
table{width:100%;border-collapse:collapse;font-size:15px}th,td{text-align:left;vertical-align:top;padding:10px;border-bottom:1px solid #ccc3b2}
th{background:#1b423e;color:white}pre{background:#143631;color:#ffe8b1;padding:1em;overflow:auto}article{padding-bottom:50px}
@media(max-width:540px){body{font-size:16px}th,td{font-size:13px;padding:5px}}
</style><header><div><b>КОНТРОЛЬ СБОРКИ &nbsp; / &nbsp; ANDROID ARM64</b>
<h1>ONE SIGNATURE<br>AI World Simulation 3.1</h1>
<p>Тестовая версия · 160 проверок симуляции пройдены · Приёмка качества ИИ открыта</p>
<nav><a href="#report">Результаты</a><a href="#shots">Кадры игры</a><a href="#device">Проверка на POCO</a></nav>''',
'<a href="https://github.com/fenixsdox/Onesignature/commit/'+sha+'">'+sha+'</a></div></header><main>']
def md(path):
 table=code=False
 for x in Path(path).read_text().splitlines()+['']:
  if x.startswith(chr(96)*3):
   out.append('</pre>' if code else '<pre>');code=not code;continue
  if code:out.append(escape(x)+'\n');continue
  if x.startswith('|'):
   if set(x)<=set('|:- '):continue
   tag='td' if table else 'th'
   if not table:out.append('<table>');table=True
   out.append('<tr>'+''.join('<'+tag+'>'+escape(cell.strip())+'</'+tag+'>' for cell in x.strip('|').split('|'))+'</tr>')
   continue
  if table:out.append('</table>');table=False
  if not x.strip():continue
  match=re.match('^(#+) (.*)',x)
  tag='p' if not match else 'h'+str(max(2,len(match[1])))
  out.append('<'+tag+'>'+escape(match[2] if match else x)+'</'+tag+'>')
out.append('<article id="report">')
md('TEST_REPORT.md')
out.append('</article><article id="shots"><h2>Кадры из Godot</h2>')
for name,label in [('packed/menu','Главное меню из извлечённого пакета Godot под Linux'),('final/desk','Кабинет и интерактивные предметы'),('final/analysis','Анализ документа до подписи'),('final/review','Оригинал, трактовка, прогноз и позиции'),('final/result','Квитанция после подписи'),('final/actors','Интересы и ресурсы групп'),('final/laws','Реестр решений'),('final/truth','Голос истины'),('final/whats','Что творится'),('final/herter','Herter')]:out.append(frame(name,label))
out.append('</article><article id="device">')
md('DEVICE_CHECKLIST.md')
out.append('</article></main></html>')
Path('../OneSignature_AI_3.1_Report.html').write_text(''.join(out))
