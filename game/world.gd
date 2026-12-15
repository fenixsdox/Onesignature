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
 s.deferred=[]
 s.futures=[]
 s.trend=[s.metrics.duplicate()]
 s.event_serial=0
 s.registry_version=4
 s.schema_version=4
 s.orders=[]
 s.next_law=0
 s.open_news=[]
 s.notices=[]
 s.visits=[]
 s.proposals=[]
 s.reports=[]
 s.ministers={}
 s.agenda={"post":2,"house":4,"visit":6,"brief":8}
 s.money={"RU":[2180.0,284.0],"DE":[4620.0,495.0],"CN":[18400.0,1450.0],"US":[28100.0,960.0]}[country]
 cabinet()
 s.media_cursor=0
 s.metrics.treasury=s.money[1]*100/s.money[0]
 s.trend=[s.metrics.duplicate()]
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
func billions(metric,m):
 if metric=="gdp_index":return m.gdp_index*s.money[0]/100.0
 if metric=="treasury":return m.treasury*s.money[0]/100.0
 return m[metric]*s.money[0]/100.0
func stamp()->String:
 return "День %d · %02d:%02d"%[s.day,int(s.clock/5),int(s.clock*12)%60]
func law(id):
 for d in s.decrees:
  if d.id==id:return d
 return {}
func fact(message,kind="government",id="",major=true):
 s.event_serial+=1
 var e={"id":s.event_serial,"country":s.country,"revision":s.revision,"snapshot":s.metrics.duplicate(),"date":stamp(),"text":message,"kind":kind,"decree":id}
 e.groups={}
 for name in s.actors:e.groups[name]={"value":s.actors[name].support,"shift":0.0}
 e.day=s.day
 if s.history:
  e.before=s.history[0].snapshot.duplicate()
  for name in e.groups:e.groups[name].shift=e.groups[name].value-s.history[0].groups[name].value
 s.history.push_front(e)
 if not major:return e
 post_batch(e)
 for o in ["truth","whats"]:
  if (major or o=="herter") and s.outlets[o]!="blocked":
   if not id and s.jobs.any(func(j):return j.stage=="E" and j.outlet==o and not event(j.event).decree):continue
   enqueue("E",{"outlet":o,"event":e.id})
 return e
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
 if raw!=p.original or p.revision!=s.revision or law(p.id) or s.end!="":return "Партия изменилась. Повторите анализ."
 var a=p.A
 var b=p.B
 var c=p.C
 for k in ["A","B","C"]:
  var err=Spec.check(k,p[k])
  if err:return err
 if Spec.precheck(raw) or a.status in ["invalid","unclear"] or Spec.meaning(raw,a):return "Требуется уточнение исходного текста"
 if b.feasibility in ["invalid","unclear"] or (b.feasibility=="impossible" and a.status!="impossible"):return "Требуется уточнение прогноза"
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
const STAGES={"queued":[0,"В очереди"],"interpreting":[15,"Смысл установлен"],"planning":[45,"Прогноз составлен"],"reacting":[65,"Реакции получены"],"validating":[80,"Проверка пройдена"],"publishing":[95,"Выпуск"],"active":[100,"В силе"],"failed":[0,"Сбой обработки"],"clarification":[0,"Уточнение"],"invalid":[0,"Отклонено секретарём"],"cancelled":[0,"Отозвано"]}
func submit(raw:String,origin="",parent=""):
 if s.end!="" or raw.strip_edges().is_empty() or raw.length()>1000:return {}
 if origin:
  for prior in s.orders:
   if prior.origin==origin and not prior.state in ["cancelled","invalid"]:return prior
 s.next_law+=1
 var id="D-"+str(s.next_law)
 var j={"id":id,"job_id":"J-"+str(s.next_law),"original":raw,"state":"queued","day":s.day,"revision":s.revision,"attempts":0,"plan":{},"reason":"","origin":origin,"parent":parent,"retry":0,"stage":"A","payload":"","basis":{}}
 s.orders.append(j)
 var bad=Spec.precheck(raw)
 if bad=="invalid":stop_order(j,"invalid","Секретарь не смог разобрать поручение.")
 elif bad=="unclear" or (not s.decrees and Spec.unresolved(raw)):stop_order(j,"clarification","Назовите адресата или предмет решения.")
 persist()
 return j
func next_order():
 for j in s.orders:
  if j.state in ["queued","interpreting","planning","reacting","validating","publishing"]:return j
 return {}
func stop_order(j,state,why):
 if law(j.id) or j.state=="cancelled":return
 j.state=state
 j.reason=why
 j.payload=""
 j.stage="A"
 j.plan={}
 persist()
func restart(j):
 if j.state!="failed" or law(j.id):return
 j.state="queued"
 j.retry+=1
 j.reason="Повторная обработка"
 persist()
func guard(j):
 if not j or j.state in ["failed","invalid","clarification","cancelled","active"] or next_order().get("id")!=j.id or law(j.id) or s.end:return "Задание уже закрыто"
 return ""
func rebase(j,p):
 if guard(j) or j.id!=p.get("id") or p.get("original")!=j.original:return "Указ изменился"
 if j.revision!=s.revision and p.has("B") and p.A.status!="impossible":
  var effect=p.B
  var base=j.basis.get(effect.metric,s.metrics[effect.metric])
  if abs(base-s.metrics[effect.metric])>5 or s.metrics.treasury<effect.cost:return "Состояние изменилось. Нужен пересчёт."
  # Recompute relative changes from the current balance, never from a cached preview.
 j.revision=s.revision
 p.revision=s.revision
 return review_plan(j.original,p)
func commit_order(j,p,edition={}):
 if guard(j):return false
 var err=rebase(j,p)
 if err:
  stop_order(j,"failed",err)
  return false
 var c=p.C
 var b=p.B
 var possible=p.A.status!="impossible"
 var before=s.metrics.duplicate()
 var moods=s.actors.duplicate(true)
 var record=p.duplicate(true)
 record.erase("trace")
 var d={"id":j.id,"raw_text":j.original,"plan":record,"author":s.leader,"created_day":j.day,"active_day":s.day,"status":"passed","reason":c.reason,"method":"signature","transitions":[[j.day,"signed"],[s.day,"passed"]],"applied":[],"dependencies":[],"remaining":0,"start":s.day+int(b.delay),"positions":reactions(p),"executable":possible,"ledger":[]}
 if c.reference:d.dependencies.append(c.reference)
 s.revision+=1
 s.decrees.push_front(d)
 if possible:
  if c.relation=="repeal":transition(law(c.reference),"repealed","Отменён "+d.id)
  s.metrics.treasury-=b.cost
  d.remaining=int(b.days) if b.op=="daily" else 1
  for id in d.positions:
   var a=s.actors[id]
   a.support=clampf(a.support+d.positions[id],0,100)
   if d.positions[id]<0:
    a.conflicts.push_front(d.id)
    if a.conflicts.size()>8:a.conflicts.pop_back()
  rebuild()
  scheduled()
 else:
  d.reason="Правительство сообщает о невозможности исполнения. "+b.assumption
  s.actors.government.support=maxf(0,s.actors.government.support-1)
 var e=fact(d.id+" · "+STATUS[d.status]+" · "+d.raw_text.left(180)+(" · Исполнение невозможно" if not possible else ""),"government",d.id)
 e.before=before
 for id in e.groups:e.groups[id].shift=e.groups[id].value-moods[id].support
 if not edition.is_empty():
  for task in (s.jobs+s.deferred):
   if task.get("event")==e.id and task.get("outlet")==edition.outlet and job_context(task):
    if task in s.deferred:
     s.deferred.erase(task)
     s.jobs.append(task)
    complete_job(task,edition.content,false)
    break
 for portfolio in PORTFOLIOS:
  if b.metric in PORTFOLIOS[portfolio]:
   request_report(portfolio,e,b.metric)
   break
 d.news_event=e.id
 d.media_pending=not has_issue(e.id)
 if possible and d.status=="passed":enqueue("F",{"id":d.id,"due":s.day+2})
 j.state="active"
 j.stage="F"
 j.reason="Выпуск готовится" if d.media_pending else "Выпуск готов"
 j.plan=record
 j.payload=""
 j.completed=s.day
 if not d.media_pending:s.open_news.append(e.id)
 if c.relation=="resign" and possible:finish("Добровольная отставка")
 persist()
 return true
func has_issue(id):
 for o in ["truth","whats"]:
  if s.media[o].any(func(post):return post.event.id==id):return true
 return false

func transition(d,status,why):
 d.status=status
 d.reason=why
 d.transitions.append([s.day,status,why])
 fact(d.id+" · "+STATUS[status]+" · "+d.raw_text.left(160)+" · "+why,"government",d.id)
func rebuild():
 s.author_bans.clear()
 for id in PRESS:s.outlets[id]="open"
 for f in s.diplomacy.values():f.mode="neutral"
 for i in range(s.decrees.size()-1,-1,-1):
  var d=s.decrees[i]
  if d.status!="passed" or not d.executable:continue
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
   fact(d.id+" · "+Spec.LABELS[b.metric]+" %.2f → %.2f"%[x,y],"economy",d.id,false)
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
    fact(f.id+" · "+v.proposal+" · "+Spec.LABELS[v.metric]+" %+.1f"%v.change,"economy",f.id)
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
  if s.clock==0:persist()
 s.clock=until
 s.rng_state=str(rng.state)
func daily():
 s.revision+=1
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
 agenda()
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
 if j.stage in ["P","H","R"]:return extra_context(j)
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
 if j.tries>=3 and (j.stage in ["H","P"] or (j.stage in ["R","E"] and not event(j.event).decree)):
  s.jobs.erase(j)
  return
 j.due=s.day+mini(j.tries,7)
 persist()
func complete_job(j,v,save=true):
 if not j in s.jobs:return
 if Spec.check(j.stage,v):defer_job(j);return
 s.jobs.erase(j)
 if j.stage in ["P","H","R"]:apply_extra(j,v);return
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
  if e.decree and law(e.decree).get("news_event",0)==e.id:
   var signed=law(e.decree)
   if not signed.executable:v.headline="Указ подписан, исполнение невозможно"
   elif signed.start>e.day:v.headline="Президент подписал указ" if j.outlet=="truth" else "Что изменит новый указ?"
  list.push_front({"who":j.who,"title":v.headline,"body":v.body,"event":e,"reach":reach,"likes":int(reach*e.snapshot.approval/500.0)})
  if list.size()>300:list.pop_back()
  if j.outlet!="herter" and e.decree:
   var d=law(e.decree)
   if d.get("media_pending",false) and e.id==d.news_event:
    d.media_pending=false
    s.open_news.append(e.id)
    for order in s.orders:
     if order.id==d.id:order.reason="Выпуск готов"
 if save:persist()

const PORTFOLIOS={
 "economy":["Экономика","gdp_index","investment","construction","trade","transport","energy"],
 "defence":["Оборона","security","military","intelligence"],
 "finance":["Финансы","treasury","tax_rate","spending","debt","inflation"],
 "foreign":["Иностранные дела","reputation","trade","migration"],
 "interior":["Внутренние дела","crime","police","justice","freedom","corruption","protest","separatism","crisis","stability","speech"],
 "health":["Здравоохранение","health","births","deaths","population_index"],
 "school":["Образование","education","services","happiness"],
 "labour":["Труд","living","unemployment","approval","government","opposition","parliament","institutions","efficiency"]}
func cabinet():
 var names={"RU":["Никита Рощин","Марк Ильин","Борис Белов","Лев Невский","Денис Климов","Артём Громов","Олег Седов","Виктор Карев"],"DE":["Пауль Майер","Эрнст Шмидт","Феликс Бауэр","Мартин Вебер","Франц Кох","Макс Мюллер","Ханс Кляйн","Роберт Фишер"],"CN":["Ли Хао","Ван Вэй","Чэнь Мин","Лю Тао","Чжао Лэй","Чжан Юн","Хуан Цзюнь","Сун Линь"],"US":["Джон Холл","Том Рид","Ли Смит","Алан Браун","Джек Белл","Дэйв Робинс","Уилл Коул","Майк Харт"]}[s.country]
 for key in PORTFOLIOS:
  var i=s.ministers.size()
  var office=PORTFOLIOS[key][0]
  if s.country=="US" and key=="foreign":office="Госдепартамент"
  if s.country=="DE" and key=="interior":office="Федеральное МВД"
  if s.country=="CN" and key=="economy":office="Комиссия по развитию"
  s.ministers[key]={"id":key,"name":names[i],"title":office,"portrait":i,"competence":rng.randi_range(51,94),"loyalty":rng.randi_range(38,84),"interests":PORTFOLIOS[key].slice(1)}
func enqueue(stage,extra):
 var j={"stage":stage,"due":s.day,"created":s.day,"tries":0}
 j.merge(extra,true)
 if s.jobs.size()<16:
  s.jobs.append(j)
 elif stage=="F" or event(extra.event).decree or stage=="P":
  s.deferred.append(j)
func refill():
 while s.jobs.size()<16 and s.deferred:
  s.jobs.append(s.deferred.pop_front())
func agenda():
 refill()
 for p in s.proposals:
  if p.status in ["open","later"] and p.deadline<s.day:resolve(p,"expired")
 for v in s.visits:
  if v.status in ["open","later"] and v.expiry<s.day:visit(v,"expired")
 if s.agenda.house<=s.day:
  s.agenda.house=s.day+rng.randi_range(3,7)
  if not (s.jobs+s.deferred).any(func(j):return j.stage=="P") and s.proposals.filter(func(p):return p.status in ["open","later"]).size()<5:
   var topics=["services","education","health","living","security","freedom","investment","transport","efficiency","stability"]
   var goal=topics[rng.randi_range(0,topics.size()-1)]
   for i in 2:
    var other=topics[rng.randi_range(0,topics.size()-1)]
    if s.metrics[other]<s.metrics[goal]:goal=other
   enqueue("P",{"metric":goal,"event":s.history[0].id})
 if s.agenda.visit<=s.day:
  s.agenda.visit=s.day+rng.randi_range(3,10)
  var id=PORTFOLIOS.keys()[rng.randi_range(0,7)]
  var m=s.ministers[id]
  var role=["Министр","Представитель бизнеса","Депутат","Дипломат","Представитель жителей"][s.visits.size()%5]
  var actor={"Министр":"government","Представитель бизнеса":"business","Депутат":"parliament","Дипломат":"government","Представитель жителей":"families"}[role]
  var goal={"Министр":m.interests[0],"Представитель бизнеса":"investment","Депутат":"efficiency","Дипломат":"trade","Представитель жителей":"services"}[role]
  var person=m.name if role=="Министр" else ["Леонид Романов","Александр Руднев","Эдуард Бек","Иван Буров","Ян Ветров","Павел Яшин"][s.visits.size()%6]
  var v={"id":"V-"+str(s.visits.size()+1),"actor":actor,"person":person,"portfolio":id,"role":role,"topic":Spec.LABELS[goal],"metric":goal,"value":s.metrics[goal],"day":s.day,"priority":2 if s.metrics[goal]<40 else 1,"expiry":s.day+8,"status":"open","events":[s.history[0].id]}
  s.visits.push_front(v)
  fact(role+" · "+person+" просит приёма. Тема — "+v.topic,"government","",false)
 if s.agenda.brief<=s.day:
  s.agenda.brief=s.day+7
  var idx=(s.day/7) as int
  var id=PORTFOLIOS.keys()[idx%8]
  var k=s.ministers[id].interests[0]
  var change=s.metrics[k]-s.trend[maxi(0,s.trend.size()-7)][k]
  var e=fact("Отчёт за неделю · "+Spec.LABELS[k]+" %.2f (%+.2f)"%[s.metrics[k],change],"economy","",abs(change)>1 or s.day%14==1)
  request_report(id,e,k)
 if s.agenda.post<=s.day:
  s.agenda.post=s.day+rng.randi_range(1,3)
  post_batch(s.history[0])
func post_batch(e):
 if s.outlets.herter=="blocked":return
 for waiting in s.jobs:
  if waiting.stage!="H":continue
  # Only coalesce work that has not been dispatched. In-flight records retain the original fact.
  if not waiting.has("people"):waiting.event=e.id
  return
 enqueue("H",{"event":e.id,"outlet":"herter"})
func request_report(id,e,k):
 if s.jobs.any(func(j):return j.stage=="R" and j.get("event")==e.id):return
 enqueue("R",{"minister":id,"metric":k,"event":e.id})
func resolve(p,op):
 if not p in s.proposals or p.status not in ["open","later"]:return
 if op=="later":
  p.status="later"
  persist()
  return
 if op=="signed":
  var order=submit(p.original_text,p.id)
  if not order:return
  p.order=order.id
 elif op in ["veto","expired"]:
  s.actors.parliament.support=maxf(0,s.actors.parliament.support-(2 if op=="veto" else 1))
  s.actors.parliament.conflicts.push_front(p.id)
  s.revision+=1
  var ev=fact(HOUSE[s.country]+(" · вето президента" if op=="veto" else " · срок рассмотрения истёк")+" · "+p.original_text,"government")
  ev.groups.parliament.shift=-2 if op=="veto" else -1
 else:return
 p.status=op
 persist()
func visit(v,op):
 if not v in s.visits or v.status not in ["open","later","meeting"]:return
 if op in ["later","meeting"]:
  v.status=op
  persist()
  return
 if not op in ["declined","heard","study","expired"]:return
 v.status=op
 var group=s.actors[v.actor]
 var shift={"declined":-1,"heard":1,"study":2,"expired":-v.priority}[op]
 group.support=clampf(group.support+shift,0,100)
 s.revision+=1
 var message={"declined":"Отказ в приёме","heard":"Представитель выслушан","study":"Запрошен доклад","expired":"Запрос просрочен"}[op]
 var e=fact(message+" · "+v.person+" · "+v.topic+" · "+group.name+" %+.1f"%shift,"government","",false)
 e.groups[v.actor].shift=shift
 v.events.append(e.id)
 if op=="study":request_report(v.portfolio,e,v.metric)
 persist()
func similar(a,b):
 var matches=0
 var words=RegEx.create_from_string("[а-яё]{4,}").search_all(a.to_lower())
 for m in words:
  if m.get_string().left(5) in b.to_lower():matches+=1
 return matches>=maxi(1,ceili(words.size()*0.65))
func extra_context(j):
 var e=event(j.event)
 if not e:return {}
 if j.stage=="P":
  return {"парламент":HOUSE[s.country],"проблема":Spec.LABELS[j.metric],"уровень":roundi(s.metrics[j.metric]),"повестка":e.text,"поддержка":roundi(s.actors.parliament.support),"охват": ["регионы","молодёжь","местные предприятия","семьи"][s.day%4],"указы":remember(Spec.LABELS[j.metric])}
 if j.stage=="R":
  var m=s.ministers[j.minister]
  return {"министр":m.title,"тема":Spec.LABELS[j.metric],"факт":e.text,"лояльность":m.loyalty,"компетентность":m.competence,"казна":roundi(billions("treasury",s.metrics))}
 if s.outlets.herter=="blocked":return {}
 j.people=s.authors.keys().filter(func(k):return s.authors[k].outlet=="herter" and not s.author_bans.has(k))
 if not j.people:return {}
 j.voice=s.media_cursor%j.people.size()
 return {"новость":e.text,"день":e.day,"тема":["личное мнение","справедливость","последствия для семьи","будущее страны","работа"][s.day%5]}
func apply_extra(j,v):
 var e=event(j.event)
 if j.stage=="P":
  for p in s.proposals:
   if similar(p.original_text,v.proposal) or (p.metric==j.metric and abs(p.value-s.metrics[j.metric])<2 and p.status in ["open","later","veto"]):return
  var item={"id":"P-"+str(s.proposals.size()+1),"author_actor_id":"parliament","original_text":v.proposal,"rationale":v.reason,"created_day":s.day,"deadline":s.day+10,"status":"open","metric":j.metric,"value":s.metrics[j.metric],"events":[e.id]}
  s.proposals.push_front(item)
  fact(HOUSE[s.country]+" предлагает проект · "+v.proposal,"government","",true)
 elif j.stage=="R":
  s.reports.push_front({"id":"R-"+str(s.reports.size()+1),"minister":j.minister,"event":e.id,"fact_ids":[e.id],"actor_id":j.minister,"topic":Spec.LABELS[j.metric],"day":s.day,"read":false,"stance":v.stance,"body":v.opinion})
 elif s.outlets.herter!="blocked":
  var people=j.people.filter(func(k):return not s.author_bans.has(k))
  if not people:return
  for i in mini(2,people.size()):
   var who=people[(j.voice+i)%people.size()]
   var body=[v.first,v.second][i]
   if s.media.herter.any(func(x):return similar(body,x.body)):continue
   var reach=int((s.metrics.population_index+e.snapshot.approval)*s.actors.workers.influence*(1.1 if i else 1.0))
   s.media.herter.push_front({"who":who,"title":"Herter","body":body,"event":e,"reach":reach,"likes":int(reach*e.snapshot.approval/500.0),"day":s.day,"reply":v.reply if people.size()>1 and i==0 else "","commenter":people[(j.voice+1)%people.size()]})
   if s.media.herter.size()>300:s.media.herter.pop_back()
  s.media_cursor+=1
 persist()
