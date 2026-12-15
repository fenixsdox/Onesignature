extends SceneTree
var failures=0
func check(ok,title):
 print(title,": ",ok)
 if not ok:failures+=1
func _initialize():
 run.call_deferred()
func run():
 var game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.w.auto_save=false
 game.w.start("CN","Тест",2026)
 game.enter()
 var store=game.Store
 var s=game.w.s.duplicate(true)
 var unknown=s.duplicate(true)
 unknown.schema_version=52
 check(store.save("future",unknown),"prepare unknown")
 check(store.read_slot("future").is_empty() and not store.save("future",s),"protect unknown")
 s.erase("trend")
 s.erase("policies")
 game.w.restore(s)
 check(game.w.s.trend.size()==1 and game.w.s.policies.pension==0,"legacy schema 1")
 game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 game._process(0.25)
 check(game.w.s.clock==s.clock,"background clock held")
 game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 game._process(0.25)
 check(game.w.s.clock>s.clock,"resume")
 game.decree()
 game.draft="Поднять пенсии на 10%"
 game.hud()
 game.decree()
 check(game.active_input.text==game.draft,"draft")
 game.w.s.revision+=1
 var w=game.w
 var a=game.ai
 a.prepare(w,"Заключить союз с Японией")
 w.s.revision+=1
 var msg=""
 while a.pending:
  await create_timer(0.075).timeout
  msg=a.poll(w)
 check("изменилась" in msg and a.answer=="" and w.s.decrees.size()==0,"stale model reply rejected")
 game.queue_free()
 await process_frame
 quit(failures)
