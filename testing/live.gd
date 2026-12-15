extends SceneTree
var w=preload("res://game/world.gd").new()
var ai=preload("res://game/analysis.gd").new()
func _initialize():
 call_deferred("run")
func run():
 w.auto_save=false
 w.start("RU","Тест",22)
 for i in 12:w.commit("Торговля с Японией",JSON.stringify({"actions":[{"intent":"trade","target_id":"JP","amount":null,"unit":"none","summary":"Торговля"}]}),w.s.revision)
 for c in JSON.parse_string(FileAccess.get_file_as_string("res://testing/AI_TEST_CASES.json")):
  var err=ai.prepare(w,c.input)
  var start=Time.get_ticks_msec()
  while ai.pending:
   await create_timer(0.1).timeout
   err=ai.poll(w)
  print(c.input," | ",Time.get_ticks_msec()-start," | ",err," | ",ai.answer)
 print("LIVE DONE")
 quit()
