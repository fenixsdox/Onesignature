extends Node3D
const SUITS=["203853","4d3b39","283c39","515567","543547","384854","34323a","413e30"]
func _ready():
 var body=preload("res://assets/v3/visitor.glb").instantiate()
 add_child(body)
 var player=body.find_children("*","AnimationPlayer",true,false)[0]
 player.play("Idle_Neutral")
 player.advance(0)
 dress(0)
func dress(i):
 var colors={"Suit":SUITS[i],"Tie":["bf4237","ac8342","586f9a","6e3440","23736a","ab4f39","698954","46619c"][i],"Hair":["281d1b","a89987","744632","3b2920","51443b","9b653b","4f5261","241913"][i],"Skin":["e8b38f","d4a985","da9371","ac7054"][i%4]}
 for mesh in find_children("*","MeshInstance3D",true,false):
  for k in mesh.mesh.get_surface_count():
   var mat=mesh.mesh.surface_get_material(k)
   if colors.has(mat.resource_name):
    var m=mat.duplicate()
    m.albedo_color=Color(colors[mat.resource_name])
    mesh.set_surface_override_material(k,m)
