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
func prepare(w,raw:String)->String:
 if pending and job.is_empty():return "Дождитесь окончания анализа"
 if pending:cancel()
 var issue=Spec.precheck(raw)
 if issue=="empty":return "Введите текст указа."
 if issue=="invalid":return "Секретарь не разобрал поручение. Сформулируйте его словами."
 if issue=="unclear":return "Уточните, что именно изменить и для кого."
 if not w.s.decrees and Spec.unresolved(raw):return "На что ссылается распоряжение? Назовите предмет решения или действующий документ."
 for m in RegEx.create_from_string("D-[0-9]+").search_all(raw):
  if not w.law(m.get_string()):return "Уточните ссылку. В архиве нет "+m.get_string()
 serial+=1
 revision=w.s.revision
 answer={"original":raw,"request":serial,"revision":revision,"id":"D-"+str(w.s.decrees.size()+1),"schema_version":2}
 started=Time.get_ticks_msec()
 turns=[]
 var input={"country":w.s.country,"law":raw}
 if w.s.decrees:input["memory"]=w.remember(raw)
 return begin("A",input)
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
  return "Истекло время обработки. Указ не подписан."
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
 if job.is_empty() and revision!=w.s.revision:return "Партия изменилась. Повторите анализ."
 var parser=JSON.new()
 var result=parser.data if parser.parse(raw)==OK else null
 var err=Spec.check(stage,result)
 var row={"stage":stage,"ms":Time.get_ticks_msec()-since,"raw":raw,"retry":retry,"input":context}
 if not err and stage=="A":err=Spec.meaning(answer.original,result)
 if not err and stage=="B" and answer.A.status!="impossible":
  if Spec.infeasible(result):answer.A.status="impossible"
  else:
   err=Spec.binding_error(answer.original,result)
   if not err:err=w.check_effect(result)
   if not err and not Spec.numbers(answer.original) and abs(w.projected(result)-w.s.metrics[result.metric])>10:err="Уточните меньший срок или масштаб прогноза"
 if not err and stage=="C":
  answer.C=result
  err=w.review_plan(answer.original,answer)
 if not err and stage=="F":
  if Spec.numbers(result.proposal).size()>0:err="Опиши событие без новых чисел"
  elif result.proposal==w.law(job.id).raw_text:err="Опиши новое последствие"
 if not err and stage=="E":
  var fact=w.event(job.event)
  var words=result.headline+" "+result.body
  if not fact:err="Событие недоступно"
  elif RegEx.create_from_string("(?i)впервые в истории|по данным источников|как сообщили|по словам").search(words.to_lower()):err="Не приписывай факт источникам и не добавляй исторические сведения"
  elif job.outlet!="herter" and w.s.media["whats" if job.outlet=="truth" else "truth"].any(func(x):return x.event.id==job.event and (x.title==result.headline or x.body==result.body)):err="Другая редакция уже написала так. Дай собственный заголовок и оценку."
  elif Spec.numbers(words).any(func(n):return not n in Spec.numbers(fact.text)):err="Не добавляй числа"
  elif ("судом" in fact.text or "рассмотрении" in fact.text) and RegEx.create_from_string("(?i)вступил в силу|закры[лвт]|приостановил (работу|строительство)|закон принят|исполнен").search(words.to_lower()):err="Решение ещё не принято"
 row.error=err
 if trace:print("TRACE ",JSON.stringify(row))
 if job.is_empty():turns.append(row)
 record(stage+" · "+str(row.ms)+" мс · "+("OK" if err=="" else err))
 if err:
  if not retry and (result is Dictionary or raw.begins_with("{")):
   retry=true
   context=JSON.stringify({"input":JSON.parse_string(context),"correction":err})
   since=Time.get_ticks_msec()
   return launch()
  return "Проверка прогноза не пройдена. "+err if result is Dictionary else "Технический сбой модели. Повторите запрос. Ничего не подписано."
 if not job.is_empty():
  w.complete_job(job,result)
  return "done"
 answer[stage]=result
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
 for j in w.s.jobs:
  if j.due>w.s.day:continue
  var input=w.job_context(j)
  if input.is_empty():w.s.jobs.erase(j);return
  job=j
  started=Time.get_ticks_msec()
  var err=begin(j.stage,input)
  if err:w.defer_job(j);job={}
  return
