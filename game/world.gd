extends RefCounted
const Store=preload("res://game/store.gd")
const NAMES={"RU":"Россия","CN":"Китай","US":"США","DE":"Германия","FR":"Франция","GB":"Британия","JP":"Япония","IN":"Индия","BR":"Бразилия","CA":"Канада","TR":"Турция","KR":"Южная Корея","IT":"Италия","ES":"Испания","AU":"Австралия","MX":"Мексика","ID":"Индонезия","SA":"Саудовская Аравия","ZA":"ЮАР","AR":"Аргентина"}
const PRESS={"truth":"Голос истины","whats":"Что творится","herter":"Herter"}
const HOUSE={"RU":"Государственная дума","DE":"Бундестаг","US":"Конгресс","CN":"Собрание представителей"}
const Spec=preload("res://game/contracts.gd")
const STATUS={"pending":"На рассмотрении","suspended":"Приостановлен судом","passed":"Действует","rejected":"Отклонён","repealed":"Отменён","expired":"Истёк","signed":"Подписан"}
const GROUPS={"workers":["Работники","living","unemployment"],"families":["Семьи","services","crime"],"business":["Предприниматели","investment","tax_rate"],"government":["Кабинет","efficiency","debt"],"parliament":["Палата","stability","corruption"],"opposition":["Оппозиция","freedom","government"],"military":["Армия","security","crisis"],"police":["Полиция","stability","crime"],"intelligence":["Спецслужбы","security","separatism"],"courts":["Суды","justice","corruption"],"civil_service":["Госслужба","efficiency","protest"]}
const EXTRA={"investment":45,"trade":50,"happiness":62,"crime":18,"services":54,"government":58,"parliament":56,"opposition":39,"justice":61,"military":65,"police":62,"intelligence":70,"corruption":32,"efficiency":65,"institutions":68,"speech":65,"reputation":55,"protest":12,"crisis":10,"separatism":7,"births":12,"deaths":10,"migration":50,"transport":50,"energy":53,"construction":47}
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
 s={"schema_version":2,"country":country,"leader":leader,"seed":str(key),"day":1,"clock":0.0,"speed":1,"revision":0,"metrics":profile.initial_metrics.duplicate(),"decrees":[],"pending_events":[],"history":[],"diplomacy":{},"institutions":{"coalition":0.0,"unrest":0,"terms":0},"media":{},"authors":{},"author_bans":{},"outlets":{},"end":""}
 for id in NAMES:
  if id!=country:s.diplomacy[id]={"relations":rng.randi_range(-20,25),"mode":"neutral"}
 var names=["Вера Мирова","Лев Невский","Анна Рощина","Егор Зорин","Нина Орлова","Олег Седых","Иван Камов","Рита Белова","Ян Лунин","Лида Громова","Тимур Левин","Алексей Белов"]
 for o in PRESS:
  s.media[o]=[]
  s.outlets[o]="open"
  for i in 3:
   var id="author_"+str(11+s.authors.size())
   s.authors[id]={"name":names.pop_at(rng.randi_range(0,names.size()-1)),"outlet":o}
 s.metrics.merge(EXTRA)
 s.actors={}
 for id in GROUPS:
  s.actors[id]={"name":GROUPS[id][0],"interests":GROUPS[id].slice(1),"support":float(rng.randi_range(38,72)),"influence":rng.randi_range(2,9),"resources":rng.randi_range(38,85),"conflicts":[]}
 s.institutions.independence=profile.judicial_review_weight*100
 s.jobs=[]
 s.futures=[]
 s.trend=[s.metrics.duplicate()]
 s.event_serial=0
 s.registry_version=2
 fact("%s %s вступает в должность."%[profile.role,leader],"government","",true)
 persist()
func restore(data:Dictionary):
 s=data.duplicate(true)
 profile=read_data("countries/"+s.country)
 rng.seed=int(s.seed)
 rng.state=int(s.rng_state)
func persist():
 s.rng_state=str(rng.state)
 if auto_save:save_error=not Store.save("auto",s)
func stamp()->String:
 return "День %d · %02d:%02d"%[s.day,int(s.clock/5),int(s.clock*12)%60]
func law(id):
 for d in s.decrees:
  if d.id==id:return d
 return {}
func fact(message,kind="government",id="",major=true):
 s.event_serial+=1
 var e={"id":s.event_serial,"country":s.country,"revision":s.revision,"snapshot":s.metrics.duplicate(),"date":stamp(),"text":message,"kind":kind,"decree":id}
 s.history.push_front(e)
 if not major and s.jobs.size()>24:return
 for o in PRESS:
  if (major or o=="herter") and s.outlets[o]!="blocked":
   s.jobs.append({"stage":"E","outlet":o,"event":e.id,"due":s.day,"tries":0})
func remember(raw):
 var ranked=[]
 for d in s.decrees:
  var score=10000 if RegEx.create_from_string(d.id+"(?![0-9])").search(raw) else 0
  for word in raw.to_lower().split(" ",false):
   if word.length()>4 and word.left(5) in d.raw_text.to_lower():score+=10
  ranked.append([score+float(d.created_day)/maxf(1,s.day),d.id,STATUS[d.status],d.raw_text.left(130)])
 ranked.sort_custom(func(a,b):return a[0]>b[0])
 return ranked.slice(0,3).map(func(a):return a.slice(1))
func projected(b):
 var x=s.metrics[b.metric]
 match b.op:
  "target":return b.value
  "percent":return x*(1.0+b.value/100.0)
  "daily":return x+b.value*b.days
 return x+b.value
func check_effect(b):
 var err=Spec.check("B",b)
 if err:return err
 if b.cost>s.metrics.treasury:return "Стоимость превышает свободный бюджет"
 var lim=bounds.get(b.metric,[0,100])
 var result=projected(b)
 if result<lim[0] or result>lim[1] or abs(result-s.metrics[b.metric])>40:return "Эффект вне допустимого диапазона"
 return ""
func named_country(id,raw):
 var title=NAMES[id].to_lower()
 var token=RegEx.create_from_string("[А-ЯЁа-яёa-zA-Z]+")
 for m in token.search_all(raw):
  var word=m.get_string()
  if word==id or word.to_lower()==title:return true
  if title.length()>4 and title.ends_with("ия") and word.to_lower().begins_with(title.left(-1)) and word.to_lower().substr(title.length()-1) in ["я","и","ю","ей","е"]:return true
 return false
func references(raw):
 var out={}
 for id in s.diplomacy:
  if named_country(id,raw):out[id]=NAMES[id]
 for id in PRESS:
  if id in raw.split(" ") or PRESS[id].to_lower() in raw.to_lower():out[id]=PRESS[id]
 for id in s.authors:
  if id in raw.split(" ") or s.authors[id].name.to_lower() in raw.to_lower():out[id]=s.authors[id].name
 for m in RegEx.create_from_string("D-[0-9]+").search_all(raw):
  var d=law(m.get_string())
  if d:out[d.id]=d.raw_text.left(70)
 return out
func reactions(p):
 var b=p.B
 var c=p.C
 var shifts={}
 if p.A.status=="impossible":return shifts
 var sign_delta=signf(projected(b)-s.metrics[b.metric])
 for id in s.actors:
  var actor=s.actors[id]
  var shift=c.support if c.actor==id else (sign_delta*(2 if b.metric==actor.interests[0] else -2 if b.metric==actor.interests[1] else 0))
  if id!=c.actor and b.cost>0 and id=="government":shift-=minf(4,b.cost*0.18)
  if shift:shifts[id]=clampf(shift,-actor.support,100-actor.support)
 return shifts
func review_plan(raw,p):
 if not p is Dictionary or not p.has_all(["A","B","C","original","revision","id","request"]):return "Нет полного плана"
 if p.get("schema_version")!=2 or typeof(p.request)!=TYPE_INT or p.request<1:return "Неизвестная версия или запрос"
 if raw!=p.original or p.revision!=s.revision or p.id!="D-"+str(s.decrees.size()+1) or s.end!="":return "Партия изменилась. Повторите анализ."
 var a=p.A
 var b=p.B
 var c=p.C
 for k in ["A","B","C"]:
  var err=Spec.check(k,p[k])
  if err:return err
 if Spec.precheck(raw) or a.status in ["invalid","unclear"] or Spec.meaning(raw,a):return "Требуется уточнение исходного текста"
 if a.status!="impossible":
  if Spec.binding_error(raw,b):return Spec.binding_error(raw,b)
  if Spec.infeasible(b):return "Уточните способ исполнения"
  if not Spec.numbers(raw) and (b.op=="target" or abs(b.value)>=4):return "Укажите масштаб изменения"
  var err=check_effect(b)
  if err:return err
 var t=c.reference
 var rel=c.relation
 if rel not in ["none","resign"] and not references(raw).has(t):return "Нет подтверждённого адресата"
 if rel=="none" and t!="":return "Для none ссылка должна быть пустой"
 if rel=="block" and RegEx.create_from_string("(?i)снят|отмен|разреш|восстанов").search(raw.to_lower()):return "Запрет противоречит исходной формулировке"
 if rel=="war" and not RegEx.create_from_string("(?i)войн|военн.*конфликт").search(raw.to_lower()):return "Не подтверждено объявление войны"
 if rel=="trade" and RegEx.create_from_string("(?i)войн|союз|альянс|санкци").search(raw.to_lower()):return "Нельзя подменять действие торговлей"
 if rel in ["conflict","repeal"]:
  if not law(t) or law(t).status!="passed" or not RegEx.create_from_string(t+"(?![0-9])").search(raw):return "Укажите ID действующего закона"
 elif rel in ["block","restore","nationalize"]:
  if not (t in s.authors or t in PRESS) or (rel=="nationalize" and t not in PRESS):return "Нужен существующий автор или издание"
  var title=PRESS[t] if t in PRESS else s.authors[t].name
  if not t in raw.split(" ") and not title.to_lower() in raw.to_lower():return "Сверьте название издания или автора"
 elif rel=="resign":
  if not "отстав" in raw.to_lower():return "Отставка требует явного распоряжения"
 elif rel!="none":
  if not s.diplomacy.has(t) or not named_country(t,raw):return "Сверьте адресата внешней политики"
 if rel!="none" and RegEx.create_from_string("(?i)(^| )не |переговор|временно|предложить|рассмотреть").search(raw.to_lower()):return "Нельзя подтвердить безусловное действие. Уточните условия."
 return ""
func route(p):
 if p.A.status=="impossible" or p.C.relation=="conflict":return "court"
 if p.C.relation in ["war","alliance","nationalize"] or p.B.cost>8 or p.B.metric in ["tax_rate","spending"]:return "vote"
 if p.C.relation=="block":return "court"
 return p.C.procedure
func commit(raw,p,revision):
 if revision!=s.revision:return "Партия изменилась"
 var err=review_plan(raw,p)
 if err:return err
 var d={"id":p.id,"raw_text":raw,"plan":p.duplicate(true),"created_day":s.day,"author":s.leader,"status":"signed","reason":"","appeal":false,"transitions":[[s.day,"signed"]],"applied":[],"dependencies":[]}
 if p.C.reference!="":d.dependencies.append(p.C.reference)
 s.revision+=1
 s.decrees.push_front(d)
 d.plan.erase("trace")
 d.sources=p.get("trace",[]).map(func(a):return {"stage":a.stage,"raw":a.raw,"error":a.error,"ms":a.ms})
 var method=route(p)
 var delay=3 if method=="vote" else (5 if method=="court" else 1)
 d.due=s.day+delay
 d.method=method
 s.pending_events.append({"id":d.id,"day":d.due,"stage":method})
 transition(d,"suspended" if method=="court" else "pending",{"court":"Проверка судом","vote":HOUSE[s.country],"ordinary":"Регистрация"}[method]+" · день "+str(d.due))
 persist()
 return d.id+" · "+STATUS[d.status]+" · "+d.reason
func transition(d,status,why):
 d.status=status
 d.reason=why
 d.transitions.append([s.day,status,why])
 fact(d.id+" · "+STATUS[status]+" · "+d.raw_text.left(160)+" · "+why,"government",d.id)
func appeal(id):
 var d=law(id)
 if d.get("status")!="rejected" or d.appeal or d.method!="court":return
 d.appeal=true
 s.revision+=1
 s.pending_events.append({"id":id,"day":s.day+3,"stage":"court"})
 transition(d,"suspended","Апелляция")
 persist()
func decide(d):
 var p=d.plan
 var c=p.C
 var b=p.B
 if p.A.status=="impossible":
  transition(d,"rejected","Неисполнимо · "+p.B.cause)
  return
 var positions=reactions(p)
 var pressure=0.0
 for id in positions:
  var party=s.actors[id]
  pressure+=positions[id]*party.influence*party.resources/1000.0
 var vote=clampf(pressure,-10,10)+s.institutions.coalition*10+profile.legislative_support*55+s.actors.parliament.support*0.35+s.metrics.approval*0.1+c.support*0.45
 var risk=(100-s.metrics.justice)*0.3+(35 if c.relation in ["block","conflict","war"] else 0)
 d.positions=positions
 d.legal={"pressure":pressure,"vote":vote,"risk":risk,"independence":s.institutions.independence}
 if d.method=="vote" and vote<50:
  transition(d,"rejected",HOUSE[s.country]+" · недостаточно голосов")
  return
 if d.method=="court" and risk*s.institutions.independence/100>(35 if d.appeal else 20):
  transition(d,"rejected","Суд установил конфликт полномочий")
  return
 if check_effect(b) or (c.relation in ["repeal","conflict"] and law(c.reference).status!="passed"):
  transition(d,"rejected","Изменились ресурсы или правовые основания")
  return
 if c.relation=="repeal":transition(law(c.reference),"repealed","Отменён "+d.id)
 s.metrics.treasury-=b.cost
 d.start=s.day+int(b.delay)
 d.remaining=int(b.days) if b.op=="daily" else 1
 for id in positions:
  var actor=s.actors[id]
  var shift=positions[id]
  actor.support=clampf(actor.support+shift,0,100)
  if shift<0:
   actor.conflicts.push_front(d.id)
   actor.conflicts.resize(mini(8,actor.conflicts.size()))
 transition(d,"passed",c.reason)
 rebuild()
 s.jobs.push_front({"stage":"F","id":d.id,"due":s.day+2,"tries":0})
 if c.relation=="resign":finish("Добровольная отставка")
func rebuild():
 s.author_bans.clear()
 for id in PRESS:s.outlets[id]="open"
 for f in s.diplomacy.values():f.mode="neutral"
 for i in range(s.decrees.size()-1,-1,-1):
  var d=s.decrees[i]
  if d.status!="passed":continue
  var c=d.plan.C
  var t=c.reference
  if c.relation in ["block","restore","nationalize"]:
   if t in PRESS:s.outlets[t]={"block":"blocked","restore":"open","nationalize":"state"}[c.relation]
   elif c.relation=="block":s.author_bans[t]=d.id
   else:s.author_bans.erase(t)
  elif c.relation in ["trade","sanction","alliance","war","peace"]:s.diplomacy[t].mode="neutral" if c.relation=="peace" else c.relation
func scheduled():
 for d in s.decrees:
  if d.status!="passed" or d.remaining<=0 or s.day<d.start or s.day in d.applied:continue
  var b=d.plan.B
  var x=s.metrics[b.metric]
  var y=x+b.value if b.op=="daily" else projected(b)
  var lim=bounds.get(b.metric,[0,100])
  if y<lim[0] or y>lim[1] or abs(y-x)>40:
   transition(d,"suspended","Предел показателя · начисление остановлено")
   rebuild()
   continue
  if not d.has("ledger"):d.ledger=[]
  d.ledger.append({"day":s.day,"metric":b.metric,"before":x,"after":y})
  s.metrics[b.metric]=y
  d.applied.append(s.day)
  d.remaining-=1
  if d.remaining==0:
   fact(d.id+" · "+b.metric+" %.2f → %.2f"%[x,y],"economy",d.id,false)
   if b.op=="daily":transition(d,"expired","Срок начислений завершён");rebuild()
 for f in s.futures.duplicate():
  if s.day>f.until or law(f.id).status!="passed":s.futures.erase(f);continue
  if s.day<f.start:continue
  var v=f.value
  var x=s.metrics[v.metric]
  if (x>v.threshold if v.trigger=="above" else x<v.threshold):
   var lim=bounds.get(v.metric,[0,100])
   if x+v.change>=lim[0] and x+v.change<=lim[1]:
    s.metrics[v.metric]+=v.change
    fact(f.id+" · "+v.proposal+" · "+v.metric+" %+.1f"%v.change,"economy",f.id)
   s.futures.erase(f)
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
  if s.clock==60:fact("Сводка · казна %.2f · уровень жизни %.1f"%[s.metrics.treasury,s.metrics.living],"economy","",false)
  if s.clock==0:persist()
 s.clock=until
 s.rng_state=str(rng.state)
func daily():
 s.revision+=1
 for e in s.pending_events.duplicate():
  if e.day<=s.day:
   s.pending_events.erase(e)
   decide(law(e.id))
 scheduled()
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
 s.institutions.revenue=m.gdp_index*m.tax_rate/100
 m.treasury+=(s.institutions.revenue-m.spending)/365.0+flow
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
 dynamics(m,flow)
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
func dynamics(m,flow):
 var tension=0.0
 for id in s.actors:
  var a=s.actors[id]
  var target=clampf(50+(m[a.interests[0]]-m[a.interests[1]])*0.45-a.conflicts.size()*2,0,100)
  a.support=lerpf(a.support,target,0.008)
  a.resources=clampf(a.resources+(a.support-50)*0.001,0,100)
  tension+=maxf(0,45-a.support)*a.influence/50.0
  if id in EXTRA and id!="business":m[id]=lerpf(float(m[id]),a.support,0.07)
  if s.day%30==0 and a.conflicts:a.conflicts.pop_back()
 m.protest=clampf(lerpf(m.protest,tension+maxf(0,55-m.living),0.05),0,100)
 m.crisis=clampf(lerpf(m.crisis,m.protest+(100-m.institutions)*0.2,0.04),0,100)
 m.stability=clampf(m.stability-maxf(0,m.crisis-40)*0.01,0,100)
 m.population_index=maxf(1,m.population_index+(m.births-m.deaths+(m.migration-50)*0.1)/3650)
 m.services=clampf(m.services+(m.transport+m.energy+m.efficiency-3*m.services)*0.0007,0,100)
 m.happiness=clampf(lerpf(m.happiness,(m.services+m.living+m.health+m.freedom)/4,0.004),0,100)
 m.investment=clampf(m.investment+(m.stability-m.corruption-35)*0.0003+flow*0.12,0,100)
 m.trade=clampf(m.trade+flow*0.15+(m.transport-50)*0.0003,0,100)
 if m.protest>50 and s.day%10==0:fact("Протесты · недовольство %.1f"%m.protest,"protest")
 if s.actors.government.support<20 and s.day%30==0:
  s.actors.government.support=40
  fact("Отставка кабинета после затяжного конфликта")
func event(n):
 for e in s.history:
  if e.id==n:return e
 return {}
func job_context(j):
 if j.stage=="F":
  var d=law(j.id)
  if not d or d.status!="passed":return {}
  return {"law":d.raw_text,"effect":d.plan.B.assumption,"rule":"Предложи новое событие без чисел в тексте, с опорой на интересы групп.","metric":d.plan.B.metric,"level":snappedf(s.metrics[d.plan.B.metric],0.1),"date":stamp()}
 var e=event(j.event)
 if not e or s.outlets[j.outlet]=="blocked":return {}
 var candidates=[]
 for id in s.authors:
  if s.authors[id].outlet==j.outlet and not s.author_bans.has(id):candidates.append(id)
 if not candidates:return {}
 j.who=candidates[e.id%candidates.size()]
 var tone={"truth":"В поддержку кабинета","whats":"Критический разбор","herter":["Личный опыт","Осторожный скепсис","С надеждой"][e.id%3]}[j.outlet]
 if s.outlets[j.outlet]=="state":tone="Официальная позиция"
 var editorial={"truth":"Почему этот шаг может помочь людям?","whats":"В чём риск для жителей?","herter":"Как я лично к этому отношусь?"}
 if s.outlets[j.outlet]=="state":editorial[j.outlet]=editorial.truth
 return {"fact":e.text,"voice":tone,"source":PRESS[j.outlet],"author":s.authors[j.who].name,"date":e.date,"question":editorial[j.outlet],"rule":"Вырази мнение в одном законченном предложении. Не пересказывай новость. Не сообщай новых событий."}
func defer_job(j):
 if not j in s.jobs:return
 j.tries+=1
 j.due=s.day+mini(j.tries,7)
 persist()
func complete_job(j,v):
 if not j in s.jobs:return
 if Spec.check(j.stage,v):defer_job(j);return
 s.jobs.erase(j)
 if j.stage=="F":
  if law(j.id).status!="passed":return
  for f in s.futures:
   if f.id==j.id:return
  s.futures.append({"id":j.id,"start":s.day+int(v.delay),"until":s.day+int(v.delay)+30,"value":v})
 else:
  var e=event(j.event)
  if not e or s.outlets[j.outlet]=="blocked" or s.author_bans.has(j.who):return
  var list=s.media[j.outlet]
  for old in list:
   if old.event.id==j.event:return
   if old.body==v.body:
    s.jobs.append(j)
    defer_job(j)
    return
  var reach=int((s.metrics.population_index+e.snapshot.approval)*s.actors.workers.influence)
  list.push_front({"who":j.who,"title":v.headline,"body":v.body,"event":e,"reach":reach,"likes":int(reach*e.snapshot.approval/500.0)})
  if list.size()>300:list.pop_back()
 persist()
