extends SceneTree
var w=preload("res://game/world.gd").new()
var ai=preload("res://game/analysis.gd").new()
func _initialize():run.call_deferred()
func run():
 w.auto_save=false
 w.start("RU","Проверка",17)
 ai.trace=true
 var j=w.submit("Открыть вечерние читальные залы в малых городах")
 var prev=""
 var t=Time.get_ticks_msec()
 while w.next_order():
  ai.tick(w)
  if prev!=j.state:
   print("STAGE ",j.state," ",w.stamp()," ",Time.get_ticks_msec()-t)
   prev=j.state
  await create_timer(0.06).timeout
  w.advance(0.24)
 print("END ",j.state," ",j.reason," laws ",w.s.decrees.size()," media ",w.s.media.truth.size())
 ai.close()
 quit(int(j.state!="active"))
