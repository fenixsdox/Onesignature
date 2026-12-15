extends SceneTree
var w=preload("res://game/world.gd").new()
const Store=preload("res://game/store.gd")
var total=0
var bad=0
func test(ok,msg):
 total+=1
 if not ok:bad+=1;printerr("FAIL "+msg)
func plan(j):
 return {"id":j.id,"request":1,"original":j.original,"revision":w.s.revision,"schema_version":2,"A":{"meaning":j.original,"status":"valid"},"B":{"feasibility":"possible","metric":"education","op":"delta","value":2,"cost":1,"days":1,"delay":0,"cause":"Доступ","assumption":"Кадры"},"C":{"relation":"none","reference":"","procedure":"court","reason":"Доступ к занятиям","actor":"families","support":3}}
func _initialize():
 w.auto_save=false
 for country in ["RU","DE","CN","US"]:
  w.start(country,"Тест",32)
  var before=w.s.metrics.duplicate()
  test(not w.submit("  "),"empty")
  test(w.submit("бвгдклж").state=="invalid" and w.s.metrics==before,"invalid")
  var one=w.submit("Открыть академию")
  var two=w.submit("Расширить приём")
  var p=plan(one)
  test(not w.commit_order(two,plan(two)) and w.s.metrics==before,"fifo")
  w.s.actors.parliament.support=0
  w.s.institutions.independence=100
  w.advance(120*2)
  test(w.commit_order(one,p) and w.law(one.id).status=="passed","no veto and rebase")
  var val=w.s.metrics.education
  test(not w.commit_order(one,p) and w.s.metrics.education==val,"duplicate")
  test(w.law(one.id).media_pending,"media delayed")
  var j=plan(two)
  two.basis=w.s.metrics.duplicate()
  w.s.revision+=1
  w.s.metrics.education+=8
  test(not w.commit_order(two,j) and two.state=="failed","stale")
  w.restart(two)
  test(w.next_order().id==two.id,"retry")
  w.stop_order(two,"cancelled","Отмена")
  test(not w.commit_order(two,j),"cancel")
  var third=w.submit("Невыполнимое распоряжение")
  var q=plan(third)
  q.A.status="impossible"
  var saved=w.s.metrics.duplicate()
  test(w.commit_order(third,q) and w.s.metrics==saved and not w.law(third.id).executable,"impossible")
  var last=w.submit("Развивать услуги")
  last.plan=plan(last)
  last.state="planning"
  last.stage="C"
  last.payload="{}"
  test(Store.save("qa",w.s) and Store.save("qa",w.s),"save")
  w.restore(Store.read_slot("qa"))
  test(w.next_order().stage=="C" and w.next_order().id==last.id,"resume")
  test(not w.commit_order(w.s.orders[1],p),"replay")
  w.advance(120*8)
  test(w.s.visits.size()>0 and w.s.ministers.size()==8,"cabinet")
  var v=w.s.visits[0]
  w.visit(v,"later")
  w.visit(v,"meeting")
  w.visit(v,"study")
  test(v.status=="study" and w.s.jobs.any(func(t):return t.stage=="R" and t.event==v.events[-1]),"meeting")
  var prop={"stage":"P","metric":"living","event":w.s.history[0].id}
  var proposal={"proposal":"Повысить доступность транспорта","reason":"Дорога до работы"}
  w.apply_extra(prop,proposal)
  var item=w.s.proposals[0]
  var snapshot=w.s.metrics.duplicate()
  w.resolve(item,"later")
  w.resolve(item,"veto")
  w.apply_extra(prop,proposal)
  test(item.status=="veto" and w.s.proposals.size()==1 and w.s.metrics==snapshot,"veto and duplicates")
  prop.metric="investment"
  w.apply_extra(prop,{"proposal":"Создать технопарк","reason":"Инновации"})
  w.resolve(w.s.proposals[0],"signed")
  test(w.s.orders[-1].original=="Создать технопарк" and w.next_order().id==last.id,"proposal fifo")
  var h={"stage":"H","event":w.s.history[0].id}
  w.extra_context(h)
  var banned=h.people[0]
  w.s.author_bans[banned]=true
  var posts={"first":"Сроки тревожат.","second":"Посмотрим на перемены.","reply":"Согласен."}
  w.apply_extra(h,posts)
  test(not w.s.media.herter.any(func(x):return x.who==banned),"author ban")
  w.s.outlets.herter="blocked"
  test(not w.extra_context(h),"platform ban")
  for i in 100:w.fact("Тест "+str(i))
  test(w.s.jobs.size()<=16 and not w.s.deferred,"backpressure")
  w.start(country,"Тест",42)
  var daily=w.submit("Повышать доступность образования ежедневно")
  var a=plan(daily)
  a.B.op="daily"
  a.B.days=6
  test(w.commit_order(daily,a),"daily")
  var amount=w.s.metrics.education
  var repeal=w.submit("Отменить "+daily.id)
  var b=plan(repeal)
  b.B.value=0
  b.C.relation="repeal"
  b.C.reference=daily.id
  test(w.commit_order(repeal,b) and w.law(daily.id).status=="repealed","repeal")
  w.advance(120*3)
  test(w.law(daily.id).applied.size()==1,"stop future changes")
  var blank=w.submit("Запретить Herter")
  var blocked=plan(blank)
  blocked.B.cost=0
  blocked.C.relation="block"
  blocked.C.reference="herter"
  test(w.commit_order(blank,blocked) and w.s.outlets.herter=="blocked","block Herter")
  var restore=w.submit("Восстановить Herter")
  var allow=plan(restore)
  allow.B.cost=99
  if allow.B.cost>w.s.metrics.treasury:
   print("RETRY after budget rejection ",country)
   test(not w.commit_order(restore,allow) and w.s.outlets.herter=="blocked","insufficient funds")
   w.restart(restore)
   allow=plan(restore)
  allow.B.cost=0
  allow.C.relation="restore"
  allow.C.reference="herter"
  test(w.commit_order(restore,allow) and w.s.outlets.herter=="open","restore Herter")
  test(w.Spec.meaning("Не менять 5 процентов",{"meaning":"Изменить 5 процентов","status":"valid"})!="","negation")
  test(w.Spec.meaning("Увеличить на 12 процентов",{"meaning":"Увеличить на 2 процента","status":"valid"})!="","number")
  test(w.Spec.literal("Повысить налог на 2 процентных пункта").get("op")=="delta","pp")
  test(w.Spec.literal("Повысить налог на 2 процента").get("op")=="percent","relative")
  test(is_equal_approx(w.Spec.cost_in_index("Развивать услуги",99,w.s.money[0]),0.01),"cap")
  test(is_equal_approx(w.Spec.cost_in_index("Направить 50 млн долларов на проект",1,w.s.money[0])*w.s.money[0]/100,0.05),"USD")
  test(w.Spec.contradiction({"op":"delta","value":2,"cause":"нет прямой связи","assumption":"без изменения"}),"causal")
  print(country," ",total)
 print("CHECKS ",total," FAIL ",bad)
 quit(int(bad>0))
