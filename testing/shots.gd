extends SceneTree
var game
func _initialize():
 run.call_deferred()
func click(label):
    for b in game.find_children("*","Button",true,false):
        if b.is_visible_in_tree() and b.text==label:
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
 for key in ["monitor","folder","telephone","smartphone","newspaper","lamp","globe","pen","decree"]:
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
 game.keyboard_override=340
 await snap("keyboard")
 game.keyboard_override=0
 game.active_input.release_focus()
 await snap("draft",6)
 await click("На рассмотрение")
 await snap("analysis",1)
 for i in 3500:
  if game.page!="analysis":break
  await create_timer(0.1).timeout
 await snap("review")
 var scroll=game.cell.get_parent()
 scroll.scroll_vertical=9999
 await snap("ratify")
 await click("Подписать")
 await create_timer(0.38).timeout
 await snap("sign",0)
 await create_timer(1.2).timeout
 await snap("result")
 await click("К столу")
 game.w.advance(120*9)
 var deadline=Time.get_ticks_msec()+150000
 for tick in 2400:
  if Time.get_ticks_msec()>=deadline:break
  if game.w.s.media.truth.size()>1 and game.w.s.media.whats.size()>1 and game.w.s.media.herter.size()>1:break
  await create_timer(0.1).timeout
 print("MEDIA ",game.w.s.media.truth.size()," / ",game.w.s.media.whats.size()," / ",game.w.s.media.herter.size()," future ", game.w.s.futures.size())
 game.write_slot("1")
 for fn in ["actors","guide","settings","diagnostics","about","licenses","pause_menu","computer","reports","laws","history","world","phone","press","slots"]:
  game.call(fn)
  await snap(fn)
 for o in ["truth","whats","herter"]:
  game.feed(o)
  await snap(o)
 game.country_details("JP")
 await snap("country_details")
 game.w.finish("Смена руководства")
 game.ending()
 await snap("end")
 print("Host frame samples ", game.frame_times.size()," mean ms ",game.frame_times.reduce(func(a,b):return a+b,0.0)/maxi(1,game.frame_times.size()))
 game.queue_free()
 for i in 5:await process_frame
 quit()
