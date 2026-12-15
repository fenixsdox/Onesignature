extends SceneTree
var w=preload("res://game/world.gd").new()
var ai=preload("res://game/analysis.gd").new()
func _initialize():
 run.call_deferred()
func run():
 w.auto_save=false
 w.start("RU","Проверка",22)
 for i in 12:w.commit("Торговля с Японией",JSON.stringify({"actions":[{"intent":"trade","target_id":"JP","amount":null,"unit":"none","summary":"Торговля"}]}),w.s.revision)
 var base=w.s.duplicate(true)
 var order=OS.get_cmdline_user_args()[0]
 var file=FileAccess.open("res://qa/final-"+order+".jsonl",FileAccess.WRITE)
 var c=0
 for line in FileAccess.get_file_as_string("res://testing/challenge.jsonl" if order=="challenge" else "res://testing/cases.jsonl").split("\n",false):
  var row=JSON.parse_string(line)
  if row.split!=order:continue
  if c==0:
   ai.prepare(w,row.text)
   ai.cancel()
  w.restore(base)
  var started=Time.get_ticks_msec()
  var msg=ai.prepare(w,row.text)
  while ai.pending:
   await create_timer(0.04).timeout
   msg=ai.poll(w)
  row.ms=Time.get_ticks_msec()-started
  row.raw=ai.first_raw
  row.retry=ai.last_raw if ai.retry else ""
  row.message=msg
  row.changed=false
  row.actual=["clarify"]
  if msg=="review":
   var a=JSON.parse_string(ai.answer).actions[0]
   row.actual=[a.intent]
   if a.target_id!=null:row.actual.append(a.target_id)
   if a.amount!=null:row.actual.append_array([null,a.amount,a.unit])
   row.commit=w.commit(row.text,ai.answer,ai.revision)
   row.changed=w.s.revision!=base.revision
   row.revision_delta=w.s.revision-base.revision
  elif "Не найдено поддерживаемое" in msg or msg.begins_with("Недоступно."):row.actual=["unsupported"]
  elif "Разделите" in msg:row.actual=["split"]
  row.exact=row.actual==row.expected
  row.state_same=w.s==base
  row.single_transaction=w.s.decrees.size()==base.decrees.size()+1 and w.s.revision==base.revision+1
  if row.changed!=row.single_transaction or (not row.changed and not row.state_same):printerr("STATE MISMATCH ",row.text)
  file.store_line(JSON.stringify(row))
  file.flush()
  c+=1
  print(c," ",row.text," ",row.actual," ",row.exact)
 quit()
