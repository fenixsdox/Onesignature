extends SceneTree
const World=preload("res://game/world.gd")
var w=World.new()
var n=0
var failures=0
func check(ok,label):
 n+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func make(raw,rel="none",ref=""):
 return {"schema_version":2,"original":raw,"request":42,"revision":w.s.revision,"id":"D-"+str(w.s.decrees.size()+1),"A":{"meaning":raw,"status":"valid"},"B":{"metric":"trade","op":"delta","value":1,"delay":0,"days":1,"cost":2,"cause":"Доход участников","assumption":"Договор исполняется"},"C":{"actor":"business","support":3,"procedure":"ordinary","reason":"Клиенты","relation":rel,"reference":ref}}
func put(p):return w.commit(p.original,p,p.revision)
func _initialize():
 w.auto_save=false
 for country in ["RU","DE","US","CN"]:
  w.start(country,"Тест",49)
  check(not w.references("читальные залы и капитал").has("IT") and w.references("с Италией").has("IT"),"whole country")
  var before=w.s.duplicate(true)
  put(make("Заключить соглашение с JP","alliance","DE"))
  put(make("Восстановить Herter","block","herter"))
  put(make("Не блокировать Herter","block","herter"))
  put(make("Переговоры с JP","war","JP"))
  check(w.s==before,"invalid relations")
  var p=make("Разрешить торговлю с JP","trade","JP")
  put(p)
  w.advance(120)
  check(w.s.diplomacy.JP.mode=="trade","treaty")
  var old=w.s.metrics.trade
  put(make("Отменить D-1","repeal","D-1"))
  w.advance(120)
  check(w.s.diplomacy.JP.mode=="neutral" and w.s.metrics.trade>old,"recompute")
  w.s.institutions.independence=0
  put(make("Запретить Herter","block","herter"))
  w.advance(120*5)
  check(w.s.outlets.herter=="blocked","block")
  var media=w.s.jobs.filter(func(j):return j.stage=="E" and j.outlet=="herter")[0]
  check(w.job_context(media).is_empty(),"block queued job")
  put(make("Снова открыть Herter","restore","herter"))
  w.advance(120)
  check(w.s.outlets.herter=="open","reopen")
  var context=w.job_context(media)
  check(not context.is_empty(),"restored job")
  var old_size=w.s.media.herter.size()
  w.complete_job(media,{"headline":"Заголовок"})
  check(media.tries==1 and media.due>w.s.day and w.s.media.herter.size()==old_size,"retry E")
  w.advance(120)
  w.complete_job(media,{"headline":"Публикация","body":"Готово"})
  w.complete_job(media,{"headline":"Публикация","body":"Готово"})
  check(w.s.media.herter.size()==old_size+1,"dedup E")
  w.s.institutions.independence=100
  w.s.metrics.justice=1
  put(make("Запретить author_11","block","author_11"))
  w.advance(120*5)
  var d=w.law("D-5")
  check(d.status=="rejected" and not w.s.author_bans,"court")
  w.appeal(d.id)
  w.appeal(d.id)
  check(d.appeal and w.s.pending_events.size()==1,"appeal once")
  w.advance(120*3)
  check(d.status=="rejected" and not w.s.author_bans,"appeal result")
  w.s.metrics.treasury=3
  put(make("Развитие региона"))
  put(make("Развитие отрасли"))
  w.advance(120)
  check(w.law("D-6").status=="passed" and w.law("D-7").status=="rejected","budget competition")
  var cp=World.new()
  cp.auto_save=false
  cp.restore(w.s)
  w.advance(120*365*2)
  cp.advance(120*365*2)
  check(w.s==cp.s,"two years")
  print(country," end day ",w.s.day," events ",w.s.history.size())
 print(n," political checks ",failures," failures")
 quit(int(failures>0))
