extends SceneTree
var ai=preload("res://game/analysis.gd").new()
func _initialize():run.call_deferred()
func run():
 ai.trace=true
 var file=FileAccess.open("res://testing/world.jsonl",FileAccess.READ)
 while not file.eof_reached():
  var line=file.get_line()
  if line.is_empty():continue
  var x=JSON.parse_string(line)
  if x.group!="unusual" or x.split!="sealed":continue
  var w=preload("res://game/world.gd").new()
  w.auto_save=false
  w.start(x.country,"Проверка",22)
  var start=Time.get_ticks_msec()
  var msg=ai.prepare(w,x.text)
  while ai.pending:
   await create_timer(0.06).timeout
   msg=ai.poll(w)
  print("RESULT ",JSON.stringify([x.text,msg,Time.get_ticks_msec()-start,ai.answer]))
 ai.close()
 quit()
