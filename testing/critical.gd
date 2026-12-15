extends SceneTree
var w=preload("res://game/world.gd").new()
var ai=preload("res://game/analysis.gd").new()
func _initialize():
 call_deferred("run")
func run():
 w.auto_save=false
 w.start("RU","Тест",22)
 for c in [{"input":"Объявить войну Японии"},{"input":"Заключить союз с Китаем"},{"input":"Поднять пенсии на 10%"},{"input":"Ввести бесплатный транспорт"}]:
  var err=ai.prepare(w,c.input)
  print(JSON.stringify([ai.sys,ai.context,ai.grammar]))
  var start=Time.get_ticks_msec()
  while ai.pending:
   await create_timer(0.1).timeout
   err=ai.poll(w)
  print(c.input," | ",Time.get_ticks_msec()-start," | ",err," | ",ai.answer)
 print("LIVE DONE")
 quit()
