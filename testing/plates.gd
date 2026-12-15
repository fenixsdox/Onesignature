extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var room=load("res://game/office.gd").new()
 root.add_child(room)
 var c=room.camera
 c.fov=36
 for key in ["monitor","folder","telephone","globe","newspaper","pen","lamp","decree"]:
  var p=room.points[key]
  c.position=p+Vector3(-0.15,0.27 if key in ["monitor","globe","lamp"] else 0.53,0.56 if key in ["monitor","globe","lamp"] else 0.22)
  c.look_at(p)
  for i in 3:await process_frame
  await RenderingServer.frame_post_draw
  var img=root.get_texture().get_image().get_region(Rect2i(135,0,1010,720))
  img.resize(640,456,Image.INTERPOLATE_LANCZOS)
  img.convert(Image.FORMAT_L8)
  img.save_png("res://assets/v3/press_"+key+".png")
 quit()
