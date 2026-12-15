extends RefCounted
const Store=preload("res://game/store.gd")
const NAMES={"RU":"Россия","CN":"Китай","US":"США","DE":"Германия","FR":"Франция","GB":"Британия","JP":"Япония","IN":"Индия","BR":"Бразилия","CA":"Канада","TR":"Турция","KR":"Южная Корея","IT":"Италия","ES":"Испания","AU":"Австралия","MX":"Мексика","ID":"Индонезия","SA":"Саудовская Аравия","ZA":"ЮАР","AR":"Аргентина"}
const PRESS={"truth":"Голос истины","whats":"Что творится","herter":"Herter"}
const HOUSE={"RU":"Государственная дума","DE":"Бундестаг","US":"Конгресс","CN":"Собрание представителей"}
const Meaning=preload("res://game/meaning.gd")
const LABEL={"peace":"Мир","pension":"Индексация пенсий, %","transport":"Бесплатный транспорт","tax":"Изменение налога, п. п.","spending":"Изменение расходов","benefit":"Пособия","ban_media":"Запрет издания","restore_media":"Восстановление издания","nationalize_media":"Национализация СМИ","ban_author":"Запрет автору","restore_author":"Восстановление автора","trade":"Торговый договор","sanction":"Санкции","alliance":"Союз","war":"Объявление войны","repeal":"Отмена указа","resign":"Отставка"}
const STATUS={"pending":"На рассмотрении","suspended":"Приостановлен судом","passed":"Исполнен","partial":"Исполнен частично","rejected":"Отклонён","repealed":"Отменён"}
var s:Dictionary
var profile:Dictionary
var rng=RandomNumberGenerator.new()
var auto_save=true
var save_error=false
var bounds:Dictionary=read_data("economy").bounds
static func read_data(key:String)->Dictionary:
 return JSON.parse_string(FileAccess.get_file_as_string("res://simulation/"+key+".json"))
func start(country:String,leader:String,key:int):
 profile=read_data("countries/"+country)
 rng.seed=key
 s={"schema_version":1,"country":country,"leader":leader,"seed":str(key),"day":1,"clock":0.0,"speed":1,"revision":0,"metrics":profile.initial_metrics.duplicate(),"decrees":[],"pending_events":[],"history":[],"diplomacy":{},"institutions":{"coalition":0.0,"unrest":0,"terms":0},"media":{},"authors":{},"author_bans":{},"outlets":{},"end":""}
 for id in NAMES:
  if id!=country:s.diplomacy[id]={"relations":rng.randi_range(-20,25),"mode":"neutral"}
 var names=["Вера Мирова","Лев Невский","Анна Рощина","Егор Зорин","Нина Орлова","Олег Седых","Иван Камов","Рита Белова","Ян Лунин","Лида Громова","Тимур Левин","Алексей Белов"]
 for o in PRESS:
  s.media[o]=[]
  s.outlets[o]="open"
  for i in 3:
   var id="author_"+str(11+s.authors.size())
   s.authors[id]={"name":names.pop_at(rng.randi_range(0,names.size()-1)),"outlet":o}
 s.trend=[s.metrics.duplicate()]
 s.policies={"pension":0.0,"transport":0}
 fact("%s %s вступает в должность. Поддержка — 60%%."%[profile.role,leader])
 persist()
func restore(data:Dictionary):
 s=data.duplicate(true)
 if not s.has("trend"):s.trend=[s.metrics.duplicate()]
 if not s.has("policies"):s.policies={"pension":0.0,"transport":0}
 profile=read_data("countries/"+s.country)
 rng.seed=int(s.seed)
 rng.state=int(s.rng_state)
func persist():
 s.rng_state=str(rng.state)
 if auto_save:save_error=not Store.save("auto",s)
func stamp()->String:
 return "День %d · %02d:%02d"%[s.day,int(s.clock/5),int(s.clock*12)%60]
func publish(outlet:String,event:Dictionary):
 if s.outlets[outlet]=="blocked":return
 var available=[]
 for id in s.authors:
  if s.authors[id].outlet==outlet and not s.author_bans.has(id):available.append(id)
 if available.is_empty():return
 var who=available[(int(s.day)+int(s.clock/5)+s.media[outlet].size())%available.size()]
 var tone="Курс правительства" if outlet=="truth" or s.outlets[outlet]=="state" else "Цена решения"
 if outlet=="herter":tone=["С места событий","Личное мнение","Обсуждают сегодня"][s.media[outlet].size()%3]
 var text="Кабинет сохраняет инициативу. Поддержка — %.1f%%."%s.metrics.approval if tone=="Курс правительства" else "Как это отразится на семьях? Индекс уровня жизни — %.1f."%s.metrics.living
 if outlet=="herter":text=["Жду подробностей от министров.","Интересно, что скажет парламент.","Какие будут последствия для бюджета?"][s.media[outlet].size()%3]
 if outlet!="herter":
  var heads={"economy":["Экономика под давлением","Бюджет теряет запас прочности"],"disaster":["Кабинет оценивает ущерб","Кто поможет пострадавшим?"],"protest":["Правительство отвечает на критику","Скандал в коридорах власти"],"science":["Исследователи добились прорыва","Что открытие даст людям?"]}
  var loyal=outlet=="truth" or s.outlets[outlet]=="state"
  if heads.has(event.kind):tone=heads[event.kind][0 if loyal else 1]
  elif event.get("decree","")!="":tone=("Кабинет и парламент" if loyal else "Вопросы к власти")+"   /   "+event.decree
  else:tone="Начало нового срока" if loyal else "Кому доверили страну?"
 s.media[outlet].push_front({"who":who,"title":tone,"body":text,"event":event})
 if s.media[outlet].size()>300:s.media[outlet].pop_back()
func fact(text:String,kind:String="government"):
 var ref=text.get_slice(" ",0) if text.begins_with("D-") else ""
 var e={"decree":ref,"id":s.history.size()+1,"country":s.country,"revision":s.revision,"snapshot":s.metrics.duplicate(),"date":stamp(),"text":text,"kind":kind}
 s.history.push_front(e)
 for o in PRESS:publish(o,e)
func law(id:String)->Dictionary:
 for d in s.decrees:
  if d.id==id:return d
 return {}
func validate(raw:String,reply:String)->Dictionary:
 var bad={"error":"Неоднозначный ответ. Уточните действие и адресата."}
 var v=JSON.parse_string(reply)
 if raw.strip_edges().is_empty() or raw.length()>1000 or not v is Dictionary or v.size()!=1 or not v.get("actions") is Array:return bad
 if v.actions.size()<1 or v.actions.size()>3:return bad
 if Meaning.guard(raw.to_lower())!="" or v.actions.size()!=1:return bad
 var used=[]
 for a in v.actions:
  if not a is Dictionary or a.size()!=5 or not a.has_all(["intent","target_id","amount","unit","summary"]):return bad
  if not a.summary is String or a.summary.length()>120 or a.summary.strip_edges().is_empty():return bad
  var k=a.intent
  var t=a.target_id
  if not k is String or not LABEL.has(k):return {"error":"Нужны подробности. Такой указ пока нельзя исполнить."}
  var topic=Meaning.TOPICS.find_key(k.replace("_author","_media"))
  var proof=Meaning.normalize(self,raw,topic)
  if not proof or proof.intent!=k or proof.target_id!=t or proof.amount!=a.amount or proof.unit!=a.unit:return bad
  if t!=null and (not t is String or t.length()>80):return bad
  if k in ["tax","spending","benefit","pension"]:
   if t!=null or not typeof(a.amount) in [TYPE_FLOAT,TYPE_INT] or not is_finite(a.amount) or abs(a.amount)>1e12 or a.amount==0:return bad
   if a.unit!=("percent" if k in ["tax","pension"] else "currency"):return bad
   var number=RegEx.create_from_string("[0-9]+(?:[.,][0-9]+)?")
   var found=false
   for token in number.search_all(raw):
    if is_equal_approx(token.get_string().replace(",",".").to_float(),abs(a.amount)):found=true
   if not found:return bad
   if k=="tax" and not ("пункт" in raw.to_lower() or "п. п." in raw):return bad
   if v.actions.size()==1:
    if a.amount>0 and RegEx.create_from_string("сниз|сократ|уменьш|пониз|минус|-[0-9]").search(raw.to_lower()):return bad
    if a.amount<0 and RegEx.create_from_string("увелич|подня|повыс|плюс|[+][0-9]").search(raw.to_lower()):return bad
   if k=="benefit" and a.amount<0:return bad
  elif a.amount!=null or a.unit!="none":return bad
  elif k.ends_with("media"):
   if not PRESS.has(t) or not (PRESS[t].to_lower() in raw.to_lower() or t in raw.split(" ")):return bad
  elif k.ends_with("author"):
   if not s.authors.has(t) or not (RegEx.create_from_string(t+"(?![0-9])").search(raw) or s.authors[t].name.to_lower() in raw.to_lower()):return bad
  elif k=="repeal":
   if not t or not law(t) or not RegEx.create_from_string(t+"(?![0-9])").search(raw) or not law(t).get("status") in ["passed","partial"]:return bad
  elif k=="transport":
   if t!=null:return bad
  elif k=="resign":
   if t!=null or v.actions.size()!=1 or not "отстав" in raw.to_lower():return bad
  elif not s.diplomacy.has(t) or not (NAMES[t].to_lower().left(4) in raw.to_lower() or t in raw.split(" ")):return bad
  if k=="trade" and "союз" in raw.to_lower() and not "торг" in raw.to_lower():return bad
  if k=="alliance" and "торг" in raw.to_lower() and not "союз" in raw.to_lower():return bad
  var key=t if t!=null else k
  if key in used:return bad
  used.append(key)
 return v
func describe(a:Dictionary)->String:
 var t=a.target_id
 var dest=NAMES.get(t,PRESS.get(t,t)) if t else ""
 if t and s.authors.has(t):dest=s.authors[t].name+" · "+PRESS[s.authors[t].outlet]
 return "%s  %s"%[LABEL[a.intent],str(a.amount) if a.amount!=null else dest]
func commit(raw:String,reply:String,revision:int)->String:
 if s.revision!=revision or s.end!="":return "Состояние изменилось"
 var v=validate(raw,reply)
 if v.has("error"):return v.error
 var d={"id":"D-"+str(s.decrees.size()+1),"raw_text":raw,"actions":v.actions,"created_day":s.day,"status":"pending","reason":"","effects":[],"repeals_id":null,"risk":0.0,"appeal":false}
 s.decrees.push_front(d)
 s.revision+=1
 var vote=false
 for a in d.actions:
  if a.intent=="resign":
   d.status="passed"
   d.reason="Добровольная отставка"
   finish(d.reason)
  if a.intent in ["tax","spending","benefit","pension","transport","war","alliance","nationalize_media"]:vote=true
  if a.intent in ["ban_author","ban_media","war","nationalize_media"]:d.risk=1.0
  if a.intent=="repeal":d.repeals_id=a.target_id
 if s.end=="":
  if vote:queue(d,"vote",3,HOUSE[s.country]+" · голосование")
  else:review(d)
 persist()
 return d.id+" · "+STATUS[d.status]+" · "+d.reason
func queue(d:Dictionary,stage:String,delay:int,why:String):
 d.reason=why+" на день "+str(int(s.day)+delay)
 s.pending_events.append({"id":d.id,"day":s.day+delay,"stage":stage})
 fact(d.id+" · "+d.reason)
func review(d:Dictionary):
 if d.risk>0:
  d.status="suspended"
  queue(d,"court",5,"Проверка компетенции судом")
 else:enact(d)
func appeal(id:String):
 var d=law(id)
 if d.get("status")!="rejected" or d.appeal or not d.get("court",false):return
 d.appeal=true
 d.status="suspended"
 s.revision+=1
 queue(d,"court",5,"Апелляция")
 persist()
func decide(e:Dictionary):
 var d=law(e.id)
 if e.stage=="vote":
  var support=clampf(profile.legislative_support+s.institutions.coalition+(s.metrics.approval-50)/200.0-d.risk*0.25,0,1)
  fact("%s · %s · за %.1f%%"%[d.id,HOUSE[s.country],100*support])
  if support>=0.5:review(d);return
  d.reason="Нет большинства"
 else:
  if rng.randf()>=profile.judicial_review_weight*d.risk*(0.6 if d.appeal else 1.0):enact(d);return
  d.reason="Суд установил конфликт с нормами"
  d.court=true
 d.status="rejected"
 fact(d.id+" · "+d.reason)
func enact(d:Dictionary):
 d.status="passed"
 var details=[]
 for a in d.actions:
  if a.intent=="repeal" and not law(a.target_id).get("status") in ["passed","partial"]:
   d.status="rejected"
   d.reason="Указ уже утратил силу"
   fact(d.id+" · "+d.reason)
   return
 for a in d.actions:
  details.append(describe(a))
  var k=a.intent
  var t=a.target_id
  if k=="repeal":
   var old=law(t)
   old.status="repealed"
   old.reason="Отменён указом "+d.id
  elif k in ["pension","transport"]:
   var extra=2.0 if k=="transport" else 0.08*a.amount
   d.effects.append({"key":"spending","delta":extra})
   d.effects.append({"key":"policy","target":k,"delta":1 if k=="transport" else a.amount})
  elif k in ["tax","spending","benefit"]:
   var m="tax_rate" if k=="tax" else "spending"
   var delta=clampf(a.amount,-s.metrics[m],(100.0 if m=="tax_rate" else 500.0)-s.metrics[m])
   if delta!=a.amount:d.status="partial"
   d.effects.append({"key":m,"delta":delta})
  elif k.ends_with("media"):
   d.effects.append({"key":"media","target":t,"value":{"ban_media":"blocked","restore_media":"open","nationalize_media":"state"}[k]})
  elif k.ends_with("author"):d.effects.append({"key":"author","target":t,"value":k=="ban_author"})
  else:
   d.effects.append({"key":"foreign","target":t,"value":k})
   var f=s.diplomacy[t]
   f.relations=clampi(f.relations+{"peace":15,"trade":8,"war":-70,"sanction":-20,"alliance":25}[k],-100,100)
 rebuild()
 s.metrics.freedom=clampf(s.metrics.freedom-8*d.risk,0,100)
 d.reason=", ".join(details)
 fact(d.id+" · "+STATUS[d.status]+" · "+d.reason)
func rebuild():
 s.metrics.tax_rate=profile.initial_metrics.tax_rate
 s.metrics.spending=profile.initial_metrics.spending
 s.policies={"pension":0.0,"transport":0}
 s.author_bans.clear()
 for id in PRESS:s.outlets[id]="open"
 for f in s.diplomacy.values():f.mode="neutral"
 for i in range(s.decrees.size()-1,-1,-1):
  var d=s.decrees[i]
  if not d.status in ["passed","partial"]:continue
  for e in d.effects:
   match e.key:
    "author":
     if e.value:s.author_bans[e.target]=d.id
     else:s.author_bans.erase(e.target)
    "media":s.outlets[e.target]=e.value
    "policy":s.policies[e.target]+=e.delta
    "foreign":s.diplomacy[e.target].mode="neutral" if e.value=="peace" else e.value
    _:s.metrics[e.key]=clampf(s.metrics[e.key]+e.delta,0,100 if e.key=="tax_rate" else 500)
func advance(seconds:float):
 if s.end!="" or seconds<=0:return
 var until=s.clock+seconds
 while until>=30*(floor(s.clock/30)+1):
  s.clock=30*(floor(s.clock/30)+1)
  if s.clock>=120:
   s.clock=0
   until-=120
   s.day+=1
   daily()
   if s.end!="":persist();return
  var topics=["Отчёт за сутки · казна %.2f"%s.metrics.treasury,"Утренняя сводка · поддержка %.1f%%"%s.metrics.approval,"Цены и доходы · инфляция %.2f%%"%s.metrics.inflation,"К вечеру · стабильность %.1f"%s.metrics.stability]
  publish("herter",{"date":stamp(),"text":topics[int(s.clock/30)],"kind":"economy"})
  if s.clock==0:persist()
 s.clock=until
 s.rng_state=str(rng.state)
func daily():
 s.revision+=1
 for e in s.pending_events.duplicate():
  if e.day<=s.day:
   s.pending_events.erase(e)
   decide(e)
 var m=s.metrics
 var flow=0.0
 for f in s.diplomacy.values():
  match f.mode:
   "trade":flow+=0.012
   "sanction":flow-=0.015
   "alliance":m.security+=0.02
   "war":
    flow-=0.25
    m.stability-=0.12
    m.population_index=maxf(1,m.population_index-0.01)
    m.health-=0.04
    m.security-=0.08
 var growth=clampf(0.02+(m.stability-70)*0.0005-maxf(0,m.inflation-5)*0.002,-0.15,0.12)
 m.treasury+=(m.gdp_index*m.tax_rate/100-m.spending)/365.0+flow
 if m.treasury<0:m.debt-=m.treasury;m.treasury=0
 m.gdp_index=maxf(1,m.gdp_index*(1+growth/365.0))
 m.inflation=clampf(m.inflation+(m.debt-50)*0.0001-(m.inflation-5)*0.01,0,100)
 m.unemployment+=clampf((5-m.unemployment)*0.01-flow*0.04,-0.2,0.2)
 m.living+=clampf((m.spending-m.tax_rate)*0.002+(65-m.living)*0.002-(m.inflation-5)*0.01,-0.2,0.2)
 m.approval+=clampf((m.living-5-m.approval)*0.01-(m.tax_rate-20)*0.002,-0.3,0.3)
 m.stability+=(m.approval-60)*0.002
 if rng.randf()<0.03:
  var ev=[["Кредитный кризис","economy","treasury",-5],["Наводнение","disaster","stability",-4],["Скандал в кабинете","protest","approval",-6],["Научное открытие","science","education",4]][rng.randi_range(0,3)]
  m[ev[2]]+=ev[3]
  if m.treasury<0:m.debt-=m.treasury;m.treasury=0
  s.institutions.coalition=rng.randf_range(-0.1,0.1)
  fact(ev[0]+" · "+str(ev[3]),ev[1])
 for k in bounds:m[k]=clampf(m[k],bounds[k][0],bounds[k][1])
 s.trend.append(m.duplicate())
 if s.trend.size()>90:s.trend.pop_front()
 s.institutions.unrest=s.institutions.unrest+1 if m.stability<15 else 0
 if s.institutions.unrest>=30 and rng.randf()<0.15:finish("Революция")
 elif m.approval<15 and s.day%30==0:finish({"DE":"Вотум недоверия","CN":"Решение руководства","US":"Импичмент","RU":"Отрешение от должности"}[s.country])
 elif (int(s.day)-1)%(int(profile.term_years)*365)==0:
  if m.approval<50:finish("Смена руководства" if s.country=="CN" else "Поражение на выборах")
  else:
   s.institutions.terms+=1
   fact("Полномочия продлены")
func finish(reason:String):
 s.end=reason
 s.speed=0
 fact(reason)
