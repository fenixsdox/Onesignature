extends SceneTree
var game
func _initialize():
 run.call_deferred()
func click(label):
    for b in game.find_children("*","Button",true,false):
        if b.is_visible_in_tree() and (b.text==label or (label=="Связь" and b.text.begins_with("Связь"))):
            var pos=b.get_global_rect().get_center()
            print(label," ",pos)
            var motion=InputEventMouseMotion.new()
            motion.position=pos
            root.push_input(motion,true)
            await process_frame
            for down in [true,false]:
                var e=InputEventMouseButton.new()
                e.position=pos
                e.global_position=pos
                e.button_index=MOUSE_BUTTON_LEFT
                e.pressed=down
                e.button_mask=1 if down else 0
                root.push_input(e,true)
                await process_frame
            return
    print("MISSING ",label)
    quit(1)
func snap(name,wait=3):
 for i in wait:await process_frame
 await RenderingServer.frame_post_draw
 var file=OS.get_environment("OUT")+"/"+name+".png"
 root.get_texture().get_image().save_png(file)
 print(name," ",game.page)
func run():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.w.auto_save=false
 game.ai.trace=true
 game.paused=true
 game.prefs.reduced=false
 await create_timer(0.35).timeout
 await snap("menu")
 await click("Новая игра")
 await snap("country")
 game.active_input.text="Вера Мирова"
 game.active_input.text_changed.emit("Вера Мирова")
 await click("Вступить в должность")
 game.w.start("RU","Вера Мирова",22)
 game.hud()
 await snap("desk")
 for p in game.room.points:print(p,game.room.camera.unproject_position(game.room.points[p]))
 if "--quick" in OS.get_cmdline_user_args():quit();return
 var targets=["monitor","folder","telephone","smartphone","newspaper","lamp","globe","pen","decree"]
 if "--live" in OS.get_cmdline_user_args():targets=["decree"]
 for key in targets:
  game.hud()
  await physics_frame
  for down in [true,false]:
   var touch=InputEventScreenTouch.new()
   touch.pressed=down
   touch.index=0
   touch.position=game.room.camera.unproject_position(game.room.points[key])
   root.push_input(touch,true)
   await process_frame
  if key=="pen":await snap("grab",0)
  await create_timer(0.52).timeout
  var target={"decree":"decree","pen":"decree","monitor":"pc","folder":"reports","telephone":"phone","smartphone":"social","newspaper":"press","lamp":"settings","globe":"world"}
  print("TAP ",key," -> ",game.page," ",game.page==target[key])
  if game.page!=target[key]:printerr("FAIL TAP ",key);quit(2);return
 await snap("decree")
 game.active_input.grab_focus()
 game.active_input.insert_text_at_caret("Открыть ночные читальные залы в малых городах")
 game.paused=false
 game.playing=false
 game.keyboard_override=340
 await snap("keyboard")
 game.keyboard_override=0
 game.active_input.release_focus()
 await snap("draft",6)
 var g=game.w
 var state=g.s
 var live="--live" in OS.get_cmdline_user_args()
 var begin=Time.get_ticks_msec()
 game.paused=not live
 await click("Подписать")
 game.playing=true
 await snap("sign",1)
 await create_timer(0.9).timeout
 await snap("submitted")
 print("RETURN ",game.page," ms ",Time.get_ticks_msec()-begin," clock ",state.clock)
 if state.orders.size()!=1 or game.page!="hud":printerr("FAIL submit");quit(2);return
 if live:
  await click("×2")
  await click("Связь")
  await snap("during")
  await click("Назад")
  await snap("progress")
  Engine.max_fps=5
  var limit=Time.get_ticks_msec()+300000
  while Time.get_ticks_msec()<limit and game.page=="hud" and g.next_order():
   await create_timer(0.2).timeout
  Engine.max_fps=30
  await snap("automatic",6)
  print("AFTER ",game.page," ",state.day," clock ",state.clock," result ",state.orders[0].state," ",state.orders[0].reason)
  if game.page=="feed":
   game.cell.get_parent().scroll_vertical=9999
   await snap("shifts")
  game.ai.close()
  game.queue_free()
  for i in 5:await process_frame
  quit(int(state.orders[0].state!="active"))
  return
 game.hud()
 for code in ["RU","DE","CN","US"]:
  game.room.change_flag(code)
  await snap("flag_"+code)
  game.room.camera.position=Vector3(-0.41,0.44,0.12)
  game.room.camera.look_at(game.room.flag.position)
  game.room.camera.fov=30
  await snap("front_"+code)
  game.room.camera.position=Vector3(-0.41,0.27,-0.85)
  game.room.camera.look_at(game.room.flag.position)
  game.room.camera.fov=30
  await snap("back_"+code)
  game.room.reset()
 game.room.change_flag("RU")
 g.advance(120*8)
 print("FIXTURES visual layout only")
 var event=g.s.history[0]
 var j={"stage":"H","event":event.id}
 g.extra_context(j)
 g.apply_extra(j,{"first":"Мне интересно, как эти меры повлияют на занятость.","second":"Сначала хотелось бы увидеть расчёты.","reply":"Надеюсь, их опубликуют."})
 g.apply_extra({"stage":"P","event":event.id,"metric":"education"},{"proposal":"Открыть вечерние классы для работающих студентов","reason":"Учёба должна быть доступна и после рабочего дня."})
 g.apply_extra({"stage":"R","event":event.id,"metric":"security","minister":"defence"},{"stance":"нейтрально","opinion":"За последнюю неделю существенных изменений не отмечено."})
 for t in state.jobs.duplicate():
  if t.stage=="E" and g.job_context(t):g.complete_job(t,{"headline":"Начало нового срока" if t.outlet=="truth" else "Чего ждать от нового кабинета?","body":"Готовность к диалогу станет главной проверкой для правительства."})
 game.phone()
 await snap("inbox")
 game.proposal(state.proposals[0])
 await snap("initiative")
 game.meeting(state.visits[0])
 await snap("meeting",7)
 game.report_view(state.reports[0])
 await snap("brief")
 game.archive("truth")
 await snap("archive")
 game.hud()
 game.write_slot("1")
 for fn in ["orders","details","ministers","actors","guide","settings","diagnostics","about","licenses","pause_menu","computer","reports","laws","history","world","phone","press","slots"]:
  game.call(fn)
  await snap(fn)
 for o in ["truth","whats","herter"]:
  game.feed(o)
  await snap(o)
  game.cell.get_parent().scroll_vertical=9900
  await snap(o+"_end")
 game.country_details("JP")
 await snap("country_details")
 game.w.finish("Смена руководства")
 game.ending()
 await snap("end")
 print("Host frame samples ", game.frame_times.size()," mean ms ",game.frame_times.reduce(func(a,b):return a+b,0.0)/maxi(1,game.frame_times.size()))
 game.queue_free()
 for i in 5:await process_frame
 quit()
