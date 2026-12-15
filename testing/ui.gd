extends SceneTree
var game
func _initialize():
 call_deferred("run")
func run():
 root.size=Vector2i(1280,720)
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 game.w.auto_save=false
 for fn in ["new_game","settings","about","licenses","slots"]:
  game.call(fn)
  await process_frame
  await process_frame
  print(fn," panel ",game.panel.size," content ",game.cell.size)
 game.w.start("RU","Проверка",17)
 game.enter()
 await process_frame
 await process_frame
 print("hud ",game.status.size," ",game.status.get_parent().size)
 for id in game.room.points:
  print(id,game.room.camera.unproject_position(game.room.points[id]))
  game.open_item(id)
  await process_frame
  await process_frame
  print(game.page," ",game.cell.size)
  game.hud()
 for fn in ["pause_menu","slots","laws","history","phone","world","reports","press"]:
  game.call(fn)
  await process_frame
  await process_frame
 for p in ["truth","whats","herter"]:
  game.feed(p)
  await process_frame
  await process_frame
 game.w.finish("Тест")
 game.ending()
 await process_frame
 game.menu()
 await process_frame
 print("UI DONE")
 quit()
