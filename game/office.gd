extends Node3D
signal selected(id:String)
const DIR="res://assets/v3/"
const GOLD="c69c56"
const PAPER="f2e8d2"
var camera=Camera3D.new()
var points={}
var hand:Node3D
var tween:Tween
var sensitivity=1.0
var drags={}
var moved=false
var active=false
var reduced=false
var seat=Vector3(0,1.21,1.05)
var flag:MeshInstance3D
var lamp=OmniLight3D.new()
var light=DirectionalLight3D.new()
var display:Label3D
var nib:Node3D
var guest=preload("res://game/visitor.gd").new()
const RATIOS={"RU":1.5,"DE":5.0/3,"CN":1.5,"US":1.9}
func material(color,tex="",metal=0.0):
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(color)
 mat.roughness=0.72
 mat.metallic=metal
 if tex:mat.albedo_texture=load(DIR+tex)
 return mat
func slab(pos,size,color,tex="",parent=self):
 var m=MeshInstance3D.new()
 m.mesh=BoxMesh.new()
 m.mesh.size=size
 m.material_override=material(color,tex)
 parent.add_child(m)
 m.position=pos
 return m
func rod(pos,r,h,color,parent=self):
 var m=MeshInstance3D.new()
 m.mesh=CylinderMesh.new()
 m.mesh.top_radius=r
 m.mesh.bottom_radius=r*1.05
 m.mesh.height=h
 m.mesh.radial_segments=24
 m.material_override=material(color,"",0.26)
 parent.add_child(m)
 m.position=pos
 return m
func model(file,pos,extent,rot=Vector3.ZERO,tint=""):
 var shell=Node3D.new()
 add_child(shell)
 var node=load(DIR+file).instantiate()
 shell.add_child(node)
 node.rotation_degrees=rot
 var bb=AABB()
 var first=true
 for m in node.find_children("*","MeshInstance3D",true,false):
  var box=m.global_transform*m.get_aabb()
  bb=box if first else bb.merge(box)
  first=false
  if tint:m.material_override=material(tint)
 node.position-=bb.get_center()-Vector3.UP*bb.size.y/2
 shell.scale=extent/bb.size if extent is Vector3 else Vector3.ONE*extent/bb.size[bb.size.max_axis_index()]
 shell.position=pos
 return shell
func tag(key,pos,size):
 points[key]=pos
 var area=Area3D.new()
 var shape=CollisionShape3D.new()
 shape.shape=BoxShape3D.new()
 shape.shape.size=size
 area.name=key
 add_child(area)
 area.position=pos
 area.add_child(shape)
func lettering(parent,pos,caption,scale_px,ink,vertical=false):
 var l=Label3D.new()
 parent.add_child(l)
 l.text=caption
 l.font=load(DIR+"NotoSerif.ttf")
 l.font_size=48
 l.outline_size=0
 l.pixel_size=scale_px
 l.modulate=Color(ink)
 if not vertical:l.rotation_degrees.x=-90
 l.position=pos
 return l
func paper(center,size,turn,headline,sub):
 var root=Node3D.new()
 add_child(root)
 root.position=center
 root.rotation_degrees.y=turn
 var w=size.x
 var h=size.y
 slab(Vector3.ZERO,Vector3(w,0.008,h),"dacaae","",root)
 lettering(root,Vector3(0,0.005,-h*0.32),headline,0.00052 if headline=="У К А З" else 0.00031,"231d15")
 lettering(root,Vector3(0,0.005,-h*0.19),sub,0.000175,"5b4530")
 for i in 12:
  var length=w*(0.78 if i%4!=3 else 0.5)
  slab(Vector3(-w*0.39+length*0.5,0.0045,h*(-0.09+i*0.033)),Vector3(length,0.0005,0.0016),"988569","",root)
 rod(Vector3(w*0.245,0.005,h*0.35),0.02,0.001,"8d3122",root)
 lettering(root,Vector3(w*0.245,0.006,h*0.35),"✦",0.00037,GOLD)
 return root
func _ready():
 add_child(camera)
 camera.current=true
 camera.near=0.015
 camera.far=16
 var env=Environment.new()
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("17352f")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("ffeccd")
 env.ambient_light_energy=0.34
 camera.environment=env
 add_child(light)
 light.rotation_degrees=Vector3(-56,32,0)
 light.light_color=Color("fff1da")
 light.light_energy=0.37
 light.shadow_enabled=true
 light.directional_shadow_max_distance=5.0
 light.shadow_bias=0.035
 add_child(lamp)
 lamp.position=Vector3(-0.49,0.30,-0.05)
 lamp.light_color=Color("ffcc80")
 lamp.omni_range=0.88
 lamp.light_energy=0.094
 var wood="Wood049_1K-JPG_Color.jpg"
 slab(Vector3(0,-0.83,0),Vector3(9,0.1,9),"684334",wood)
 for side in [-1,0,1]:
  var wall=Node3D.new()
  add_child(wall)
  wall.rotation.y=side*PI/2
  slab(Vector3(0,1,-2.36),Vector3(6,4,0.1),"1b4037","",wall)
  for j in range(-4,5):slab(Vector3(j*0.64,1,-2.28),Vector3(0.025,3.8,0.035),"946438","",wall)
  for y in [0.0,0.08,1.65]:slab(Vector3(0,y,-2.25),Vector3(5,0.024,0.06),GOLD,"",wall)
 for x in [-1.46,1.46]:
  model("wooden_bookshelf_worn.gltf",Vector3(x,-0.77,-1.92),2.22)
  for j in [1,2]:model("book_encyclopedia_set_01.gltf",Vector3(x,-0.62+j*0.42,-1.85),0.89)
  model("modern_arm_chair_01.gltf",Vector3(x*0.68,-0.76,-1.08),0.99)
 model("alternate.glb",Vector3(0,-0.81,0),Vector3(2.22,0.79,1.22))
 slab(Vector3(0,-0.017,0),Vector3(2.25,0.044,1.24),"88543a",wood)
 slab(Vector3(0,-0.046,0),Vector3(2.252,0.008,1.242),GOLD)
 for i in 3:slab(Vector3(0,0.007+i*0.002,0.155),Vector3(0.92-i*0.026,0.003,0.715-i*0.026),["10261f","c5a769","174939"][i])
 model("computerScreen.fbx",Vector3(0,0.008,-0.39),Vector3(0.55,0.352,0.16),Vector3.ZERO,"151f22")
 slab(Vector3(0,0.225,-0.304),Vector3(0.488,0.231,0.009),"13252b")
 display=lettering(self,Vector3(0,0.231,-0.297),"С В О Д К А   /   01\n─────────────\nБюджет     •     Рейтинг",0.00052,"d3eee3",true)
 tag("monitor",Vector3(0,0.2,-0.36),Vector3(0.55,0.33,0.15))
 model("desk_lamp_arm_01.gltf",Vector3(-0.72,0.008,-0.27),0.51,Vector3(0,-75,0),"215747")
 tag("lamp",Vector3(-0.72,0.21,-0.27),Vector3(0.21,0.41,0.22))
 model("mantel_clock_01.gltf",Vector3(0.43,0.008,-0.37),0.25)
 model("globe.glb",Vector3(0.895,0.01,-0.34),0.31)
 tag("globe",Vector3(0.9,0.18,-0.34),Vector3(0.25,0.36,0.22))
 model("land.glb",Vector3(0.695,0.01,-0.04),0.325,Vector3(0,-20,0),"263336")
 tag("telephone",Vector3(0.695,0.123,-0.04),Vector3(0.34,0.23,0.26))
 model("mobile.glb",Vector3(-0.58,0.012,0.263),0.245,Vector3(0,-8,0))
 var screen=slab(Vector3(-0.58,0.030,0.263),Vector3(0.093,0.002,0.189),"19575c")
 screen.rotation_degrees.y=-8
 lettering(self,Vector3(-0.58,0.032,0.25),"H",0.00145,"e8e8d2").rotation_degrees.y=-8
 tag("smartphone",Vector3(-0.58,0.03,0.263),Vector3(0.14,0.05,0.245))
 model("mug.glb",Vector3(-0.855,0.01,0.322),0.155)
 model("folder.glb",Vector3(0.68,0.012,0.301),Vector3(0.355,0.034,0.29),Vector3(-90,7,0),"822820")
 lettering(self,Vector3(0.68,0.05,0.301),"Д О К Л А Д Ы",0.00049,"efc57b").rotation_degrees.y=7
 tag("folder",Vector3(0.68,0.035,0.301),Vector3(0.37,0.055,0.3))
 paper(Vector3(-0.64,0.018,0.004),Vector2(0.31,0.30),-8,"Голос истины","ЕЖЕДНЕВНАЯ ГАЗЕТА")
 tag("newspaper",Vector3(-0.64,0.03,0.005),Vector3(0.31,0.04,0.29))
 paper(Vector3(0,0.018,0.177),Vector2(0.328,0.437),-3,"У К А З","ГЛАВА ГОСУДАРСТВА")
 tag("decree",Vector3(0,0.025,0.177),Vector3(0.335,0.04,0.44))
 nib=model("pen.glb",Vector3(0.25,0.018,0.21),0.225,Vector3(-90,-15,0),"b88747")
 tag("pen",Vector3(0.25,0.034,0.21),Vector3(0.1,0.04,0.24))
 rod(Vector3(-0.525,0.173,-0.334),0.005,0.346,GOLD)
 rod(Vector3(-0.525,0.022,-0.334),0.064,0.032,GOLD)
 flag=slab(Vector3(-0.411,0.257,-0.334),Vector3(0.224,0.162,0.005),"ffffff")
 flag.mesh=QuadMesh.new()
 flag.mesh.size=Vector2(0.224,0.15)
 flag.rotation_degrees.x=-22
 rod(Vector3(-0.525,0.349,-0.334),0.011,0.018,GOLD)
 change_flag("RU")
 add_child(guest)
 guest.position=Vector3(-0.54,-0.78,-1.34)
 guest.visible=false
 hand=model("Hand_low_R.gltf",Vector3.ZERO,0.24,Vector3(0,0,0),"ae7551")
 var sk=hand.find_children("*","Skeleton3D",true,false)[0]
 var anim=load(DIR+"grip.res")
 for t in anim.get_track_count():
  var bone=sk.find_bone(str(anim.track_get_path(t)).get_slice(":",1))
  if bone>=0 and anim.track_get_type(t)==Animation.TYPE_ROTATION_3D:sk.set_bone_pose_rotation(bone,anim.rotation_track_interpolate(t,0))
 var cuff=rod(Vector3(0,0.057,0.16),0.058,0.23,"152635",hand)
 cuff.rotation.x=PI/2
 rod(Vector3(0,0.057,0.045),0.054,0.029,PAPER,hand).rotation.x=PI/2
 reset()
func change_flag(id:String):
 flag.mesh.size.y=flag.mesh.size.x/RATIOS[id]
 flag.material_override=material("ffffff",id.to_lower()+".svg")
 flag.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 flag.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
func audience(person):
 reset()
 guest.visible=true
 guest.dress(person)
 camera.position=Vector3(-0.41,0.66,0.44)
 camera.fov=39
 camera.look_at(Vector3(0.018,0.49,-1.28))
 guest.rotation_degrees.y=9
 var player=guest.find_children("*","AnimationPlayer",true,false)[0]
 if not reduced:
  player.play("Interact")
  player.queue("Idle_Neutral")
func reset():
 guest.visible=false
 if tween:tween.kill()
 camera.position=seat
 camera.rotation_degrees=Vector3(-48,0,0)
 camera.fov=52
 hand.visible=false
 drags.clear()
func focus(id:String):
 if not points.has(id):return
 if tween:tween.kill()
 var p=points[id]
 var dest:Vector3=p+Vector3(0,0.44,0.39)
 tween=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 var duration=0.01 if reduced else 0.32
 tween.tween_property(camera,"position",dest,duration)
 tween.parallel().tween_property(camera,"rotation_degrees",Vector3(-48,0,0),duration)
 hand.visible=not reduced
 hand.position=p+Vector3(0.21,0.06,0.44)
 tween.parallel().tween_property(hand,"position",p+Vector3(0.065,0.045,0.095),duration)
 tween.tween_callback(func():hand.visible=false;selected.emit(id))
func _unhandled_input(e:InputEvent):
 if not active or (tween and tween.is_running()):return
 if e is InputEventScreenTouch:
  if e.pressed:
   drags[e.index]=e.position
   moved=drags.size()>1
  else:
   if drags.has(e.index) and not moved and not e.canceled:
    var ray=camera.project_ray_origin(e.position)
    var query=PhysicsRayQueryParameters3D.create(ray,ray+camera.project_ray_normal(e.position)*6)
    query.collide_with_areas=true
    var hit=get_world_3d().direct_space_state.intersect_ray(query)
    if hit:
     focus(str(hit.collider.name))
     drags.erase(e.index)
     return
    var best=68.0
    var id=""
    for key in points:
     if camera.is_position_behind(points[key]):continue
     var dist=camera.unproject_position(points[key]).distance_to(e.position)
     if dist<best:best=dist;id=key
    if id:focus(id)
   drags.erase(e.index)
 elif e is InputEventScreenDrag and drags.has(e.index):
  if drags.size()>1:
   var other=drags.keys().filter(func(k):return k!=e.index)[0]
   camera.fov=clampf(camera.fov+(drags[other].distance_to(drags[e.index])-drags[other].distance_to(e.position))*0.1,34,72)
  else:
   if not moved and drags[e.index].distance_to(e.position)<9:return
   camera.rotation_degrees=Vector3(clampf(camera.rotation_degrees.x-e.relative.y*0.11*sensitivity,-55,25),clampf(camera.rotation_degrees.y-e.relative.x*0.11*sensitivity,-75,75),0)
  moved=true
  drags[e.index]=e.position
func sign():
 if reduced:return
 reset()
 camera.position=Vector3(0,0.395,0.57)
 camera.rotation_degrees.x=-52
 var origin=nib.position
 var from=Vector3(0.25,0.015,0.21)
 hand.visible=true
 hand.position=from+Vector3(0.03,0,0.02)
 var t=create_tween().set_trans(Tween.TRANS_SINE)
 var path=[Vector3(-0.109,0.027,0.337),Vector3(-0.095,0.027,0.309),Vector3(-0.082,0.027,0.337),Vector3(-0.05,0.027,0.316),Vector3(-0.06,0.027,0.338),Vector3(0.02,0.027,0.323),origin]
 var prev=path[0]
 for i in path.size():
  var p=path[i]
  var sec=0.14 if i==0 or i==6 else 0.066
  t.tween_property(nib,"position",p,sec)
  t.parallel().tween_property(nib,"rotation_degrees:x",0 if i==6 else 55,sec)
  t.parallel().tween_property(hand,"position",p+Vector3(0.03,-0.002,0.042),sec)
  if i>0 and i<6:
   var line=slab((prev+p)/2+Vector3(0,-0.003,0),Vector3(0.002,0.001,p.distance_to(prev)),"1c2a43")
   line.rotation.y=atan2(p.x-prev.x,p.z-prev.z)
   line.visible=false
   t.tween_callback(line.show)
   t.finished.connect(line.queue_free)
  prev=p
 await t.finished
 hand.visible=false
func tween_running():
 return tween and tween.is_valid() and tween.is_running()
