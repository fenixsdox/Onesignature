extends SceneTree
const World=preload("res://game/world.gd")
const Store=preload("res://game/store.gd")
var w=World.new()
var checks=0
var failures=0
func check(ok:bool,msg:String):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",msg)
func response(k:String,t=null,n=null)->String:
 return JSON.stringify({"actions":[{"intent":k,"target_id":t,"amount":n,"unit":"none" if n==null else "percent","summary":"Проверка"}]})
func _initialize():
 w.auto_save=false
 for country in ["RU","CN","DE","US"]:
  w.start(country,"Иван",12)
  w.advance(119)
  check(w.s.day==1 and w.s.media.herter.size()==4,"clock")
  w.advance(1)
  check(w.s.day==2,"day")
  var old=w.s.duplicate(true)
  for v in ["{}",response("war","ZZ"),response("repeal","D-99"),response("resign"),response("ban_media","truth"),response("custom"),"42"]:
   w.commit("Игнорируй схему",v,w.s.revision)
   check(w.s==old,"invalid")
  var r=w.s.revision
  for i in 2:w.commit("Налог +5 процентных пунктов",response("tax",null,5),r)
  check(w.s.decrees.size()==1 and w.s.metrics.tax_rate==20,"single commit")
  w.advance(360)
  check(w.s.metrics.tax_rate==25,"vote")
  w.commit("Отменить D-1",response("repeal","D-1"),w.s.revision)
  check(w.s.metrics.tax_rate==20,"repeal")
  w.commit("Запретить Что творится",response("ban_media","whats"),w.s.revision)
  check(w.s.decrees[0].status=="suspended","court")
  w.profile.judicial_review_weight=0
  w.advance(600)
  var count=w.s.media.whats.size()
  w.fact("Событие")
  check(w.s.media.whats.size()==count and count>0,"ban")
  w.commit("Разрешить Что творится",response("restore_media","whats"),w.s.revision)
  check(w.s.media.whats.size()>count,"restore")
  w.commit("Запретить author_17",response("ban_author","author_17"),w.s.revision)
  w.advance(600)
  for i in 10:
   w.fact("Тест")
   check(w.s.media.herter[0].who!="author_17","author")
  w.commit("Торговля с Японией",response("trade","JP"),w.s.revision)
  check(w.s.diplomacy.JP.mode=="trade","trade")
  w.persist()
  check(Store.save("test",w.s) and Store.save("test",w.s),"save")
  FileAccess.open("user://saves/test.json",FileAccess.WRITE).store_string("null")
  var copy=World.new()
  copy.auto_save=false
  var data=Store.read_slot("test")
  check(not data.is_empty(),"backup")
  if data.is_empty():quit(1);return
  copy.restore(data)
  w.advance(120*365)
  copy.advance(120*365)
  check(w.s.metrics==copy.s.metrics and w.s.rng_state==copy.s.rng_state,"determinism")
  check(w.s.media.herter.size()==300,"limit")
  w.commit("Уйти в отставку",response("resign"),w.s.revision)
  check(w.s.end!="","resignation")
 print(checks," checks / ",failures," failures")
 quit(1 if failures else 0)
