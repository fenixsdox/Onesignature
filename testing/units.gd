extends SceneTree
var ai=preload("res://game/analysis.gd").new()
func _initialize():run.call_deferred()
func run():
 ai.trace=true
 var errors=0
 for x in [["Установить налог 15%",15],["Снизить налог на 2 процентных пункта",18],["Увеличить инвестиции на 2,5%",46.125]]:
  var w=preload("res://game/world.gd").new()
  w.auto_save=false
  w.start("RU","Проверка",22)
  var saved=w.s.duplicate(true)
  var start=Time.get_ticks_msec()
  var msg=ai.prepare(w,x[0])
  while ai.pending:
   await create_timer(0.06).timeout
   msg=ai.poll(w)
  print("RESULT ",JSON.stringify([x[0],msg,Time.get_ticks_msec()-start,ai.answer]))
  if msg!="review" or w.s!=saved:errors+=1;continue
  if not is_equal_approx(w.projected(ai.answer.B),x[1]):errors+=1;continue
  print("COMMIT ",w.commit(x[0],ai.answer,ai.revision))
  w.advance(120*10)
  print("DECISION ",w.law("D-1").status," ",w.law("D-1").get("ledger"))
  if w.law("D-1").status=="passed" and (not w.law("D-1").get("ledger") or not is_equal_approx(w.law("D-1").ledger[0].after,w.law("D-1").ledger[0].before*1.025 if ai.answer.B.op=="percent" else x[1])):errors+=1
  ai.cancel()
 ai.close()
 print("errors ",errors)
 quit(int(errors>0))
