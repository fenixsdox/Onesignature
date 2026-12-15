extends SceneTree
func _initialize():run.call_deferred()
func run():
 var man=preload("res://game/visitor.gd").new()
 root.add_child(man)
 var cam=Camera3D.new()
 root.add_child(cam)
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color.WHITE
 env.ambient_light_energy=0.61
 cam.environment=env
 cam.position=Vector3(0,1.485,1.28)
 cam.fov=36
 var light=DirectionalLight3D.new()
 root.add_child(light)
 light.rotation_degrees=Vector3(-36,-32,0)
 light.light_energy=0.86
 for i in 8:
  man.dress(i)
  man.rotation_degrees.y=18 if i%2 else -18
  env.background_color=Color(["678b80","a28a69","658299","906552"][i%4])
  for k in 4:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://assets/v3/portrait%d.png"%i)
 quit()
