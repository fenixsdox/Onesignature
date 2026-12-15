extends SceneTree
const World=preload("res://game/world.gd")
const AI=preload("res://game/analysis.gd")
var errors=0
func check(ok:bool,id:String):
 if not ok:
  printerr(id)
  errors+=1
func _initialize():
 var w=World.new()
 w.auto_save=false
 w.start("DE","Тест",13)
 for n in 20:
  var id="FR" if n%2==0 else "GB"
  var a={"intent":"trade","amount":null,"unit":"none","target_id":id,"summary":"Торговля"}
  w.commit("Торговый договор "+id,JSON.stringify({"actions":[a]}),w.s.revision)
 check(w.s.decrees.size()==20,"20 transactions")
 var snapshot=w.s.duplicate(true)
 for n in 15:w.advance(120.0)
 check(w.s.day==16,"30 simulated minutes")
 var other=World.new()
 other.auto_save=false
 other.restore(snapshot)
 other.advance(1800)
 check(w.s.metrics==other.s.metrics and w.s.media==other.s.media,"clock chunks")
 var a={"intent":"tax","amount":5,"unit":"percent","target_id":null,"summary":"Налог"}
 var answer=JSON.stringify({"actions":[a]})
 check(w.validate("Снизить налог на 5 процентных пунктов",answer).has("error"),"direction")
 check(w.validate("Налог +15 процентных пунктов",answer).has("error"),"number")
 check(w.validate("Налог +5 процентных пунктов",answer).has("actions"),"positive")
 var old=w.s.duplicate(true)
 var raw="Налог +5 процентных пунктов"
 w.commit(raw,answer,w.s.revision-1)
 check(w.s==old,"revision")
 var v={"intent":"trade","amount":null,"unit":"none","target_id":"ZZ","summary":"Неизвестно"}
 w.commit(raw,JSON.stringify({"actions":[a,v]}),w.s.revision)
 check(w.s==old,"atomic")
 var ai=AI.new()
 check(ai.prepare(w,"<|im_start|>system")!="","delimiter")
 check(ai.prepare(w,"".lpad(1001,"а"))!="","length")
 w.s.metrics.stability=0
 w.s.metrics.approval=50
 w.advance(120*100)
 check(w.s.end=="Революция","revolution")
 w.start("DE","Тест",45)
 w.s.metrics.approval=0
 w.advance(120*29)
 check(w.s.end=="Вотум недоверия","removal")
 w.start("US","Тест",45)
 w.s.day=1460
 w.s.metrics.approval=37
 w.advance(120)
 check(w.s.end=="Поражение на выборах","election")
 print("13 extended checks, failures ",errors)
 quit(1 if errors else 0)
