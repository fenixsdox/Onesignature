extends SceneTree
func _initialize():
 var o=load("res://assets/v3/visitor.glb").instantiate()
 root.add_child(o)
 for mesh in o.find_children("*","MeshInstance3D",true,false):
  print(mesh.name," ",mesh.get_aabb()," ",mesh.get_surface_override_material_count())
  for i in mesh.get_surface_override_material_count():print(mesh.mesh.surface_get_material(i).resource_name)
 for a in o.find_children("*","AnimationPlayer",true,false):print(a.get_animation_list())
 quit()
