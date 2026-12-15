extends SceneTree
var game
var failures=0
func verify(condition:bool,tag:String):
 if not condition:
  failures+=1
  printerr("FAIL ",tag)
 else:print("OK ",tag)
func press(title:String):
 for b in game.ui.find_children("*","Button",true,false):
  if b.text==title and not b.disabled:
   b.pressed.emit()
   return
 verify(false,title)
func _initialize():
 call_deferred("test")
func test():
 root.size=Vector2i(1600,720)
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.w.auto_save=false
 await process_frame
 press("Новая игра")
 game.leader="Ирина"
 press("Вступить в должность")
 verify(game.page=="hud","new game")
 game.w.s.speed=5
 press("Указ")
 await create_timer(0.55).timeout
 verify(game.page=="decree","focus document")
 game.draft="Запретить газету Что творится"
 press("На рассмотрение")
 verify(game.page=="analysis","local inference started")
 var t=game.w.s.clock
 press("Отменить анализ")
 verify(not game.ai.pending and game.w.s.decrees.size()==0,"cancel")
 press("Повторить анализ")
 for i in 800:
  if game.page!="analysis":break
  await create_timer(0.1).timeout
 verify(game.w.s.clock==t and game.w.s.speed==5,"clock held at x5")
 verify(game.page=="review","review real output")
 if game.page=="review":
  press("Подписать")
  await create_timer(1.5).timeout
  verify(game.w.s.decrees.size()==1 and game.w.s.decrees[0].status=="suspended","judicial review")
  press("К столу")
  await create_timer(0.2).timeout
  verify(game.w.s.clock>t and game.w.s.speed==5,"resume")
 print("Failures: ",failures)
 quit(1 if failures else 0)
