extends SceneTree
var ai=preload("res://game/analysis.gd").new()
func _initialize():run.call_deferred()
func run():
 ai.trace=true
 var w=preload("res://game/world.gd").new()
 w.auto_save=false
 w.start("RU","Проверка",22)
 for text in ["Установить налог 15%","Снизить налог на 2 процентных пункта","Учредить день тишины во всех парках","Остановить вращение Земли за сутки","Изменить её по старому образцу","Финансировать бесплатные вечерние занятия для взрослых"]:
  var start=Time.get_ticks_msec()
  var saved=w.s.duplicate(true)
  var msg=ai.prepare(w,text)
  while ai.pending:
   await create_timer(0.06).timeout
   msg=ai.poll(w)
  if saved!=w.s:printerr("FAIL unconfirmed mutation");quit(2);return
  print("RESULT ",JSON.stringify([text,msg,Time.get_ticks_msec()-start,ai.answer]))
  ai.cancel()
 ai.close()
 quit()
