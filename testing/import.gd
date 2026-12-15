extends SceneTree
func _initialize():
 for file in DirAccess.get_files_at("res://assets/v3"):
  if file.get_extension() not in ["gltf","glb","fbx"]:continue
  var s=load("res://assets/v3/"+file).instantiate()
  root.add_child(s)
  var bb=AABB()
  var count=0
  for m in s.find_children("*","MeshInstance3D",true,false):
   var tr=m.transform
   var n=m.get_parent()
   while n!=root:
    tr=n.transform*tr
    n=n.get_parent()
   var b=tr*m.get_aabb()
   bb=b if count==0 else bb.merge(b)
   count+=m.mesh.get_faces().size()/3
  print(file," ",count," ",bb)
  s.free()
 quit()
