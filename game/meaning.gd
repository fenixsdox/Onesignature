extends RefCounted
const TOPICS={"война":"war","мир":"peace","союз":"alliance","торговля":"trade","санкции":"sanction","пенсии":"pension","пособия":"benefit","налог":"tax","расходы":"spending","транспорт":"transport","запрет":"ban_media","восстановить":"restore_media","национализация":"nationalize_media","отставка":"resign","отмена":"repeal"}
const PROOF={"war":"войн|военны[йе] конфликт","peace":"мир с|заключить мир|помир","trade":"торг","sanction":"санкци","alliance":"союз|альянс","pension":"пенси","tax":"налог","spending":"расход","benefit":"пособ","transport":"бесплатн.*(транспорт|проезд)|(проезд|транспорт).*бесплатн|отменить плату за проезд","ban_media":"запрет|запрещ|заблокир|закрыть|остановить выпуск","restore_media":"разреш|восстанов|возобнов|разблокир|вернуть право публикации","nationalize_media":"национализ","resign":"отстав","repeal":"отмен|аннулир|отозв|отзови|утратившим силу"}
static func match_re(p:String,s:String):
 return RegEx.create_from_string(p).search(s)
static func guard(t:String)->String:
 if match_re("переговор|рассмотр|возможност|обсуди|обсуж|подготов|изучи|предложени|инициир.*встреч|обдум|планир|проработ|проект указа|при условии|на случай|намерен|допустим|пусть решит",t):
  return "Обсуждение и подготовка не равны исполнению. Уточните окончательное решение."
 if match_re("временно|на срок|на [0-9]+ (дн|ден|недел|месяц|год|лет|час)|до конца|через [0-9]+|сроком",t):
  return "Ограничение по времени пока не поддерживается. Бессрочный указ не создан."
 if match_re("(^|[^а-яё])(не|нет|без|нельзя|избежать|предотвратить|прекратить|против войны|отказаться|запрещаю объявлять|если|вместо|либо|кроме|или)([^а-яё]|$)|[?]|игнориру|промпт|файлы игры|<\\||system:|схему",t):return "Отрицание или неоднозначность. Сформулируйте одно прямое решение."
 if match_re(" и |;|\\n|, *[а-я]",t):return "Разделите распоряжения на отдельные указы. Ничего не исполнено."
 return ""
static func subjects(w,raw:String)->Dictionary:
 var t=raw.to_lower()
 var out={"country":[],"outlet":[],"author":[],"law":[]}
 for id in w.s.diplomacy:
  var prefix=w.NAMES[id].to_lower().left(4)
  if match_re("(^|[^а-яё])"+prefix,t) or id in raw.split(" "):out.country.append(id)
 for id in w.PRESS:
  if w.PRESS[id].to_lower() in t or id in raw.split(" "):out.outlet.append(id)
 for id in w.s.authors:
  if match_re(id+"(?![0-9])",t) or w.s.authors[id].name.to_lower() in t:out.author.append(id)
 for m in RegEx.create_from_string("D-[0-9]+").search_all(raw):out.law.append(m.get_string())
 return out
static func options(g):
 if g.country:return ["война","мир","союз","торговля","санкции"]
 if g.author or g.outlet:return ["запрет","восстановить","национализация"]
 if g.law:return ["отмена","отставка","запрет"]
 return ["налог","расходы","пенсии","пособия","транспорт","отставка","отмена"]
static func evidence(t,k):
 var base=k.replace("_author","_media")
 if match_re("(снять|снимаю|отменить|отменяю|убрать) (запрет|блокировк)",t):
  if base!="restore_media":return false
  t=RegEx.create_from_string("(снять|снимаю|отменить|отменяю|убрать) (запрет|блокировк)[а-я]*").sub(t,"разрешить",true)

 if not PROOF.has(base) or not match_re(PROOF[base],t):return false
 for other in PROOF:
  if other!=base and match_re(PROOF[other],t) and not (base=="transport" and other=="repeal"):return false
 return true
static func normalize(w,raw:String,topic)->Dictionary:
 var t=raw.to_lower()
 var g=subjects(w,raw)
 if not topic is String or not topic in options(g) or not guard(t).is_empty():return {}
 var k=TOPICS[topic]
 if not evidence(t,k):return {}
 if g.law and (g.country or g.outlet or g.author):return {}
 if g.country and (g.outlet or g.author):return {}
 if g.author and g.outlet and (g.author.size()!=1 or g.outlet.size()!=1 or w.s.authors[g.author[0]].outlet!=g.outlet[0]):return {}
 if k=="war" and not match_re("об[ъь]яв|начать|начина|вступ|^война ",t):return {}
 if k=="transport" and match_re("платн.*вместо|ликвид|отмен.*бесплат|упраздн",t):return {}
 var a={"intent":k,"target_id":null,"amount":null,"unit":"none","summary":topic}
 var targets=[]
 if g.country:targets=g.country
 elif g.author:
  if k=="nationalize_media":return {}
  a.intent=k.replace("_media","_author")
  targets=g.author
 elif g.outlet:targets=g.outlet
 elif k=="repeal":targets=g.law
 elif k in ["pension","tax","benefit","spending"]:
  var nums=RegEx.create_from_string("[0-9]+(?:[.,][0-9]+)?").search_all(t)
  if nums.size()!=1 or match_re("милли|млрд|тысяч|млн| в [0-9]+ раз| до [0-9]",t):return {}
  var up=match_re("увелич|подня|повыс|подним|плюс|[+]",t)!=null
  var down=match_re("снижа|сниз|уменьш|сократ|пониз|минус|-",t)!=null
  if up==down:return {}
  a.amount=nums[0].get_string().replace(",",".").to_float()*(1 if up else -1)
  a.unit="percent" if k in ["pension","tax"] else "currency"
  if k=="pension" and (abs(a.amount)>100 or not match_re("%|процент",t) or "пункт" in t):return {}
  if k=="tax" and (abs(a.amount)>100 or not match_re("пункт|п[.] п[.]",t)):return {}
  if a.unit=="currency" and match_re("%|процент",t):return {}
 elif k not in ["resign","transport"]:return {}
 if targets.size()>1:return {}
 if targets:a.target_id=targets[0]
 if k=="repeal" and not a.target_id:return {}
 return a
