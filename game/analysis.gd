extends RefCounted
const Spec=preload("res://game/contracts.gd")
const LABEL={"A":"Смысл документа","B":"Прогноз и ресурсы","C":"Мнения институтов","E":"Редакции","F":"Развитие событий"}
var plugin=Engine.get_singleton("LocalAI") if Engine.has_singleton("LocalAI") else null
var serial=0
var records=[]
var pending=false
var started=0
var since=0
var elapsed=0
var answer={}
var revision=-1
var stage=""
var context=""
var link_options={}
var retry=false
var job={}
var host={}
var worker=Thread.new()
var wait_start=false
var generation=0
var turns=[]
var trace=false
func record(line):
 records.push_front("#%d   %s"%[serial,line])
 if records.size()>40:records.pop_back()
var current={}
var prepared={}
var edition={}
func checkpoint(w):
 if not current:return
 current.stage=stage
 current.state={"A":"queued","B":"interpreting","C":"planning","E":"validating"}.get(stage,"queued")
 current.payload=context
 current.plan=answer.duplicate(true)
 current.trace=turns.duplicate(true)
 current.again=retry
 current.prepared=prepared.duplicate(true)
 current.attempts+=1
 if stage=="B" and not retry:current.basis=w.s.metrics.duplicate()
 w.persist()
func start_order(w,j):
 current=j
 job={}
 edition={}
 prepared=j.get("prepared",{}).duplicate(true)
 turns=j.get("trace",[]).duplicate(true)
 serial+=1
 started=Time.get_ticks_msec()
 revision=w.s.revision
 if j.payload:
  context=j.payload
  stage=j.stage
  retry=j.get("again",false)
  answer=j.plan.duplicate(true)
  link_options=w.references(j.original)
  since=Time.get_ticks_msec()
  return launch()
 for m in RegEx.create_from_string("D-[0-9]+").search_all(j.original):
  if not w.law(m.get_string()):return "Уточните ссылку. В архиве нет "+m.get_string()
 answer={"original":j.original,"request":serial,"revision":revision,"id":j.id,"schema_version":2}
 j.revision=revision
 var input={"country":w.s.country,"law":j.original}
 if w.s.decrees:input["memory"]=w.remember(j.original)
 return begin("A",input)
func tick(w):
 if w.s.end:return
 if current and w.guard(current):cancel()
 if pending and job:
  background(w)
  return
 var j=w.next_order()
 if not j:
  background(w)
  return
 if not current and j.state in ["reacting","publishing"] and j.plan.has("C"):
  current=j
  answer=j.plan.duplicate(true)
  edition=j.get("edition",{}).duplicate(true)
  turns=j.get("trace",[]).duplicate(true)
 if current and current.state in ["reacting","publishing"] and current.revision!=w.s.revision:
  var issue=w.rebase(j,answer)
  if issue.contains("пересчёт") and j.get("rebases",0)<1:
   j.rebases=1
   j.state="queued"
   j.plan={}
   j.again=true
   j.reason=issue
   current={}
   w.persist()
   return
 if current and current.state=="publishing":
  w.commit_order(current,answer,edition)
  current={}
  answer={}
  return
 if current and current.state=="reacting":
  var error=w.rebase(j,answer)
  if error:
   w.stop_order(j,"failed",error)
   current={}
   return
  var outlet=""
  for o in ["truth","whats"]:
   if w.s.outlets[o]!="blocked":
    outlet=o
    break
  if not outlet:
   current.state="publishing"
   w.persist()
   return
  prepared={"outlet":outlet,"text":answer.original}
  var launched=begin("E",{"fact":answer.original,"source":w.PRESS[outlet],"status":"Подписан указ. Описывай решение президента, не его реализацию.","voice":"Поддержка" if outlet=="truth" else "Критический взгляд","rule":"Краткое мнение об этой мере, до десяти слов."})
  if launched:current.state="publishing"
  else:checkpoint(w)
  return
 var result=""
 if not current:
  stage="A"
  result=start_order(w,j)
  if not result:checkpoint(w);return
 else:
  var count=turns.size()
  result=poll(w)
  if not result:
   if pending and turns.size()!=count:checkpoint(w)
   return
 if result=="review":
  j.state="reacting"
  j.plan=answer.duplicate(true)
  j.payload=""
  w.persist()
  return
 if stage=="E" and j.plan.has("C"):
  if result=="edition":edition={"outlet":prepared.outlet,"content":answer.E}
  else:answer=j.plan.duplicate(true);edition={}
  j.edition=edition.duplicate(true)
  j.state="publishing"
  j.payload=""
  w.persist()
  return
 var state="invalid" if result.begins_with("Секретарь") else ("clarification" if "Уточните" in result or "Требуется уточнение" in result else "failed")
 w.stop_order(j,state,result)
 current={}
func revoke(w,j):
 if j==current:cancel()
 w.stop_order(j,"cancelled","Отозвано до вступления в силу")

func begin(k,data):
 stage=k
 retry=false
 context=JSON.stringify(data)
 since=Time.get_ticks_msec()
 return launch()
func read_worker(stream):
 return stream.get_line()
func launch()->String:
 var sys=Spec.spec[stage].system
 var grammar=Spec.spec[stage].grammar
 # The retry changes decoding instructions only. Keep editorial limits out of the fact payload.
 if stage=="H":grammar=grammar.replace("{2,130}","{15,99}")
 if retry and stage in ["E","H","P","R","F"]:
  sys="Ответь предельно кратко. "+sys
  grammar=grammar.replace("{2,130}","{2,104}")
 if stage=="B":
  var literal=Spec.literal(answer.original)
  var lines=grammar.split("\n")
  if literal:
   for idx in lines.size():
    for key in ["metric","op"]:
     if lines[idx].begins_with(key+" ::="):lines[idx]=key+" ::= "+JSON.stringify(JSON.stringify(literal[key]))
   grammar="\n".join(lines)+"\nestimate ::= "+JSON.stringify(str(literal.value))
  elif not Spec.numbers(answer.original):
   for idx in lines.size():
    if lines[idx].begins_with("op ::="):lines[idx]='op ::= "\\"delta\\"" | "\\"percent\\"" | "\\"daily\\""'
   grammar="\n".join(lines)+'\nestimate ::= "-"? [0-3] ("." [0-9] [0-9]?)?'
  if "estimate ::=" in grammar:grammar=grammar.replace('",\\"value\\":" number','",\\"value\\":" estimate')
 if stage=="C":
  sys+=" В reason объясни пользу или вред конкретной меры для выбранной стороны. Упомяни сам предмет решения."
  var possible=["none"]
  if "отстав" in answer.original.to_lower():possible.append("resign")
  for id in link_options:
   if id.begins_with("D-"):possible.append_array(["conflict","repeal"])
   elif id.length()==2:possible.append_array(["trade","war","peace","sanction","alliance"])
   else:possible.append_array(["restore","block","nationalize"])
  var lines=grammar.split("\n")
  for idx in lines.size():
   if lines[idx].begins_with("actor ::="):lines[idx]="actor ::= "+" | ".join(answer.candidates.map(func(k):return JSON.stringify(JSON.stringify(k))))
   if lines[idx].begins_with("relation ::="):lines[idx]="relation ::= "+" | ".join(possible.map(func(k):return JSON.stringify(JSON.stringify(k))))
   if lines[idx].begins_with("reference ::="):lines[idx]="reference ::= "+" | ".join(([""]+link_options.keys()).map(func(k):return JSON.stringify(JSON.stringify(k))))
  grammar="\n".join(lines)
 wait_start=false
 if plugin:
  if not plugin.analyze(sys,context,grammar):wait_start=true
 elif OS.get_name()=="Linux":
  if not host or not OS.is_process_running(host.pid):
   host=OS.execute_with_pipe(ProjectSettings.globalize_path("res://.deps/analyze"),[ProjectSettings.globalize_path("res://.deps/Qwen3-1.7B-Q4_K_M.gguf"),"4","pipe"],true)
  if not host:return "Не удалось запустить локальный модуль"
  host.stdio.store_string(context.replace("~","\\u007e")+"\t"+grammar.replace("\n","~")+"\t"+sys+"\n")
  host.stdio.flush()
  if worker.start(read_worker.bind(host.stdio))!=OK:return "Ошибка очереди"
 else:return "Локальный модуль не найден"
 pending=true
 return ""
func cancel():
 current={}
 prepared={}
 edition={}
 if pending and plugin:plugin.abortRequest()
 if worker.is_started():
  if host and OS.is_process_running(host.pid):OS.kill(host.pid)
  worker.wait_to_finish()
  host={}
 pending=false
 wait_start=false
 job={}
 answer={}
func close():
 cancel()
 if host:
  if OS.is_process_running(host.pid):OS.kill(host.pid)
  host={}
func poll(w)->String:
 if not pending:return ""
 if Time.get_ticks_msec()-since>115000:
  cancel()
  return "Истекло время обработки. Можно повторить."
 if wait_start:return launch()
 var raw=""
 if plugin:
  raw=plugin.poll()
  if raw=="":return ""
 else:
  if worker.is_alive():return ""
  raw=str(worker.wait_to_finish()).get_slice("\t",1).strip_edges()
 pending=false
 elapsed=Time.get_ticks_msec()-started

 var parser=JSON.new()
 var result=parser.data if parser.parse(raw)==OK else null
 var err=Spec.check(stage,result)
 var row={"stage":stage,"ms":Time.get_ticks_msec()-since,"raw":raw,"retry":retry,"input":context}
 if not err and stage=="A":err=Spec.meaning(answer.original,result)
 if not err and stage=="B" and answer.A.status!="impossible":
  if result.feasibility=="invalid":return "Секретарь не смог разобрать распоряжение."
  if result.feasibility=="unclear":return "Уточните действие и адресата. "+result.cause
  if result.feasibility=="impossible" or Spec.infeasible(result):answer.A.status="impossible"
  else:
   result.cost=Spec.cost_in_index(answer.original,result.cost,w.s.money[0])
   err=Spec.binding_error(answer.original,result)
   if Spec.contradiction(result):err="Выбери непосредственно затронутый показатель или нулевой эффект"
   if not err:err=w.check_effect(result)
   if not err and not Spec.numbers(answer.original) and abs(w.projected(result)-w.s.metrics[result.metric])>10:err="Уточните меньший срок или масштаб прогноза"
 if not err and stage=="C":
  if result.reason.length()>=125 and not result.reason.ends_with("."):
   var cut=maxi(result.reason.rfind(", "),result.reason.rfind(". "))
   if cut>=26:result.reason=result.reason.left(cut)+"."
   elif not result.reason.ends_with("."):result.reason=result.reason.left(result.reason.rfind(" "))+"…"
  answer.C=result
  err=w.rebase(current,answer)
 if not err and stage=="F":
  if Spec.numbers(result.proposal).size()>0:err="Опиши событие без новых чисел"
  elif result.proposal==w.law(job.id).raw_text:err="Опиши новое последствие"
 if not err and stage=="E":
  var fact=prepared if current else w.event(job.event)
  var outlet=prepared.outlet if current else job.outlet
  if current and (answer.A.status=="impossible" or answer.B.delay>0):
   # An editorial forecast must never serve as a completion notice.
   var lead="Президент подписал указ" if outlet=="truth" else "Что изменит новый указ?"
   if answer.A.status=="impossible":lead="Подписанный указ невозможно исполнить"
   result.headline=lead
  var words=result.headline+" "+result.body
  if not fact:err="Событие недоступно"
  elif current and (answer.A.status=="impossible" or answer.B.delay>0) and RegEx.create_from_string("(?i)открыты|закрыты|созданы|выполнен|завершен|завершён|реализован|построены|уже ").search(result.body):err="Нет подтверждения исполнения"
  elif RegEx.create_from_string("(?i)впервые в истории|по данным источников|как сообщили|по словам").search(words.to_lower()):err="Не приписывай факт источникам и не добавляй исторические сведения"
  elif not current and outlet!="herter" and w.s.media["whats" if job.outlet=="truth" else "truth"].any(func(x):return x.event.id==job.event and (x.title==result.headline or x.body==result.body)):err="Другая редакция уже написала так. Дай собственный заголовок и оценку."
  elif Spec.numbers(words).any(func(n):return not n in Spec.numbers(fact.text)):err="Не добавляй числа"
  elif ("судом" in fact.text or "рассмотрении" in fact.text) and RegEx.create_from_string("(?i)вступил в силу|закры[лвт]|приостановил (работу|строительство)|закон принят|исполнен").search(words.to_lower()):err="Решение ещё не принято"
 if not err and stage in ["E","H","P","R","F"]:
  for k in result:
   var value=result[k]
   if value is String and value.length()>10:
    if RegEx.create_from_string("(?i)законч.{1,5} мысль|коротко.{0,2} предложени|верни json|по факту из журнала|исправь ошибку|от первого лица|без имён и цифр").search(value):
     err="Нужен содержательный отклик"
     break
    if stage=="H":
     value=RegEx.create_from_string("(?i)^(надежда|сомнение|ответ|скептик|гражданин) *: *").sub(value,"")
    var end=value.rfind(". ")
    if value.length()>=130 and end>=24:value=value.left(end+1)
    if value.length()>=130 or value.ends_with(",") or value.ends_with(":") or value.ends_with("-"):err="Закончи мысль. Одно короткое предложение.";break
    result[k]=value
  if stage=="H":
   if w.similar(result.first,result.second):err="Нужны разные позиции"
   if result.first.split(" ",false).size()<3 or result.second.split(" ",false).size()<3:err="Недостаточный текст публикации"
  if stage=="R" and result.opinion.split(" ",false).size()<4:err="Министр должен объяснить позицию"
  if stage=="P" and (result.proposal.split(" ",false).size()<3 or result.reason.split(" ",false).size()<2):err="Нужна мера с обоснованием"
 row.error=err
 if trace:print("TRACE ",JSON.stringify(row))
 if job.is_empty():turns.append(row)
 record(stage+" · "+str(row.ms)+" мс · "+("OK" if err=="" else err))
 if err:
  if stage=="C" and err.contains("пересчёт") and current and current.get("rebases",0)<1:
   current.rebases=1
   current.state="queued"
   current.payload=""
   current.plan={}
   current.reason=err
   current={}
   w.persist()
   return ""
  if not retry and (result is Dictionary or raw.begins_with("{")):
   if current:current.reason="Повтор · "+err
   retry=true
   if stage not in ["E","H","P","R","F"]:context=JSON.stringify({"input":JSON.parse_string(context),"correction":err})
   since=Time.get_ticks_msec()
   return launch()
  return "Проверка прогноза не пройдена. "+err if result is Dictionary else "Технический сбой модели. Повторите запрос. Эффекты не применены."
 if not job.is_empty():
  w.complete_job(job,result)
  return "done"
 answer[stage]=result
 if stage=="E":return "edition"
 match stage:
  "A":
   if result.status=="invalid":return "Секретарь не разобрал распоряжение."
   if result.status=="unclear":return "Уточните поручение · "+result.meaning
   var metrics={}
   for k in w.s.metrics:metrics[k]=snappedf(w.s.metrics[k],0.1)
   return begin("B",{"law":answer.original,"meaning":result.meaning,"metrics":metrics,"laws":w.remember(answer.original),"day":w.s.day})
  "B":
   var actors={}
   for id in w.s.actors:
    var a=w.s.actors[id]
    if result.metric in a.interests or id in ["government","opposition","families","workers"]:
     actors[id]=[a.name,int(a.support),a.interests,a.conflicts.size()]
   answer.candidates=actors.keys()
   link_options=w.references(answer.original)
   return begin("C",{"law":answer.original,"forecast":[result.cause,result.assumption,result.metric,result.value],"status":answer.A.status,"country":w.s.country,"house":w.HOUSE[w.s.country],"actors":actors,"references":link_options,"legal":w.profile.judicial_review_weight})
  "C":
   answer.trace=turns.duplicate(true)
   return "review"
 return ""
func background(w):
 if pending:
  if job.is_empty():return
  var j=job
  var result=poll(w)
  if result!="":
   if result!="done":w.defer_job(j)
   job={}
  return
 w.refill()
 var candidates=w.s.jobs.duplicate()
 var priority={"P":0,"R":2,"H":1,"E":3,"F":4}
 candidates.sort_custom(func(a,b):return priority[a.stage]+a.get("created",a.due)*0.4<priority[b.stage]+b.get("created",b.due)*0.4)
 for j in candidates:
  if j.due>w.s.day:continue
  var input=w.job_context(j)
  if input.is_empty():w.s.jobs.erase(j);return
  job=j
  started=Time.get_ticks_msec()
  var err=begin(j.stage,input)
  if err:w.defer_job(j);job={}
  return
