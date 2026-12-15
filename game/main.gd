extends Node
const World=preload("res://game/world.gd")
const Store=preload("res://game/store.gd")
const Office=preload("res://game/office.gd")
const Analysis=preload("res://game/analysis.gd")
const CREAM="f1e7d0"
const GOLD="e2bf79"
const INK="102b26"
const LABELS=preload("res://game/contracts.gd").LABELS
const MODE={"neutral":"Нейтралитет","trade":"Торговля","sanction":"Санкции","war":"Конфликт","alliance":"Союз"}
var w=World.new()
var ai=Analysis.new()
var room=Office.new()
var ui=Control.new()
var effects=AudioStreamPlayer.new()
var ambient=AudioStreamPlayer.new()
const DIR="res://assets/v3/"
var font=load(DIR+"NotoSerif.ttf")
var sans=load(DIR+"Inter.ttf")
var frame_times=[]
var search_laws=""
var search_world=""
var latest=""
var start_cam=0.0
var active_input:Control
var keyboard_override=0
var page=""
var playing=false
var paused=false
var prefs={"sound":true,"fps":30,"sensitivity":1.0,"size":20,"reduced":false,"quality":true}
var status:Label
var cell:VBoxContainer
var panel:PanelContainer
var selected="RU"
var leader=""
var back_to:Callable
var inbox
var ticket:Button
var meter:ProgressBar
var previous=""
var draft=""
var paper=false
var importing=false
var cfg=ConfigFile.new()
var config:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game_config.json"))
var title_status:Label
func _ready():
 ui.theme=Theme.new()
 ui.theme.default_font=sans
 ui.theme.default_font_size=20
 for type in ["LineEdit","TextEdit"]:
  ui.theme.set_stylebox("normal",type,style("fff5df","b59a68",4))
  ui.theme.set_stylebox("focus",type,style("fff8e6","947437",4))
  for key in ["font_color","caret_color","font_selected_color"]:ui.theme.set_color(key,type,Color("202e2c"))
  ui.theme.set_color("font_placeholder_color",type,Color("655946"))
 add_child(room)
 room.selected.connect(open_item)
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(ui)
 ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
 if OS.get_name()=="Android":
  get_viewport().size_changed.connect(safe_insets)
  safe_insets.call_deferred()
 add_child(effects)
 add_child(ambient)
 ambient.stream=load("res://assets/room.wav")
 ambient.finished.connect(func():
  if prefs.sound:ambient.play())
 cfg.load("user://settings.cfg")
 for k in prefs:prefs[k]=cfg.get_value("game",k,prefs[k])
 apply_settings()
 menu()
func safe_insets():
 var r=DisplayServer.get_display_safe_area()
 var win=DisplayServer.window_get_size()
 if r.size.x<1 or win.x<1:return
 ui.anchor_left=clampf(float(r.position.x)/win.x,0,0.12)
 ui.anchor_right=clampf(float(r.end.x)/win.x,0.88,1)
 ui.anchor_top=clampf(float(r.position.y)/win.y,0,0.1)
 ui.anchor_bottom=clampf(float(r.end.y)/win.y,0.90,1)
func apply_settings():
 Engine.max_fps=prefs.fps
 room.sensitivity=prefs.sensitivity
 room.reduced=prefs.reduced
 room.light.shadow_enabled=prefs.quality
 get_viewport().scaling_3d_scale=1.0 if prefs.quality else 0.75
 if prefs.sound and DisplayServer.get_name()!="headless" and not "Dummy" in OS.get_cmdline_args():
  if not ambient.playing:ambient.play()
 else:ambient.stop()
 for k in prefs:cfg.set_value("game",k,prefs[k])
 cfg.save("user://settings.cfg")
func sound(id="click"):
 if not prefs.sound or DisplayServer.get_name()=="headless":return
 effects.stream=load("res://assets/"+id+".wav")
 effects.play()
func style(bg:String,edge:String,radius:int=9)->StyleBoxFlat:
 var s=StyleBoxFlat.new()
 s.bg_color=Color(bg)
 s.border_color=Color(edge)
 s.set_border_width_all(1)
 s.set_corner_radius_all(radius)
 s.content_margin_left=16
 s.content_margin_right=16
 s.content_margin_top=8
 s.content_margin_bottom=8
 return s
func text(parent:Node,value:String,size:int=0,color:String="",wrap=true)->Label:
 var l=Label.new()
 l.text=value
 l.add_theme_color_override("font_color",Color(color if color else ("252824" if paper else CREAM)))
 l.add_theme_font_size_override("font_size",size if size else int(prefs.size))
 if size>=30 or paper:l.add_theme_font_override("font",font)
 if wrap:l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 parent.add_child(l)
 return l
func row(parent:Node)->HBoxContainer:
 var h=HBoxContainer.new()
 h.add_theme_constant_override("separation",10)
 parent.add_child(h)
 return h
func button(parent:Node,caption:String,fn:Callable,primary=false)->Button:
 var b=Button.new()
 b.text=caption
 b.custom_minimum_size.y=54
 var keys={"Назад":"arrow-left","Новая игра":"feather","Настройки":"settings","Продолжить":"play","Об игре":"book-open","Выход":"power","Меню":"pause","Сохранения":"save","Архив указов":"file-text","К указу":"feather","К столу":"arrow-left","Подписать":"feather","На рассмотрение":"landmark","Сохранить или загрузить":"save"}
 if keys.has(caption):
  b.icon=load(DIR+keys[caption]+".svg")
  b.add_theme_constant_override("h_separation",12)
  b.add_theme_color_override("icon_normal_color",Color(INK if primary else GOLD))
  b.add_theme_color_override("icon_disabled_color",Color("74867c"))
 b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_font_size_override("font_size",int(prefs.size))
 b.add_theme_stylebox_override("normal",style(GOLD if primary else ("1a4540" if page!="pc" else "233c44"),"eaca8c" if primary else "426059"))
 b.add_theme_stylebox_override("pressed",style("89592e",GOLD))
 b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
 b.add_theme_stylebox_override("disabled",style("162e2c","354d42"))
 b.add_theme_color_override("font_disabled_color",Color("82928c"))
 b.add_theme_stylebox_override("hover",style("456257",GOLD))
 b.add_theme_color_override("font_color",Color(INK if primary else CREAM))
 b.add_theme_color_override("font_hover_color",Color.WHITE)
 b.pressed.connect(func():
  if b.is_inside_tree() and not b.disabled:
   sound()
   fn.call())
 parent.add_child(b)
 return b
func clear(next:String):
 if is_instance_valid(active_input) and active_input.has_focus():active_input.release_focus()
 active_input=null
 if page=="meeting":room.reset()
 page=next
 room.active=next=="hud"
 paper=false
 status=null
 panel=null
 title_status=null
 for c in ui.get_children():
  ui.remove_child(c)
  c.queue_free()
func place(n:Control,left:float,top:float,right:float,bottom:float):
 ui.add_child(n)
 n.anchor_left=left
 n.anchor_right=right
 n.anchor_top=top
 n.anchor_bottom=bottom
func screen(id:String,title:String,back:Callable=Callable(),light=false):
 clear(id)
 back_to=back
 paper=light
 var shade=ColorRect.new()
 shade.color=Color("06151277" if id=="menu" else "051612ad")
 if id=="meeting":shade.color=Color("06151212")
 place(shade,0,0,1,1)
 panel=PanelContainer.new()
 var digital=id in ["pc","world","phone","social","diagnostics"]
 var box=style("f1e7d0" if light else ("12252c" if digital else "0e2925fa"),"c4a064" if not digital else "477579",5)
 box.content_margin_left=30
 box.content_margin_right=30
 box.content_margin_top=20
 box.content_margin_bottom=21
 box.shadow_size=20
 box.shadow_color=Color("05070666")
 if id=="social":
  box.set_corner_radius_all(34)
  box.set_border_width_all(6)
  box.bg_color=Color("0c1e26")
 if id=="pc":box.bg_color=Color("102328")
 if id=="feed":box.set_corner_radius_all(1)
 panel.add_theme_stylebox_override("panel",box)
 if id in ["settings","pause","phone","slots","analysis","diagnostics","confirm","ending"]:place(panel,0.22,0.075,0.78,0.925)
 elif id=="meeting":place(panel,0.51,0.08,0.96,0.92)
 elif id=="feed":place(panel,0.15,0.025,0.85,0.975)
 elif id=="social":place(panel,0.29,0.025,0.71,0.975)
 elif id in ["decree","review","result"]:place(panel,0.165,0.04,0.835,0.96)
 else:place(panel,0.095,0.045,0.905,0.955)
 if not prefs.reduced:
  panel.modulate.a=0.2
  panel.create_tween().tween_property(panel,"modulate:a",1,0.18)
 var shell=VBoxContainer.new()
 shell.add_theme_constant_override("separation",12)
 panel.add_child(shell)
 var top=row(shell)
 var mast=text(top,title,38 if id=="feed" else 32,"28271e" if paper else ("91d6d1" if digital else GOLD))
 if digital:mast.add_theme_font_override("font",sans)
 if id=="feed":mast.add_theme_color_override("font_color",Color("203d35" if title==World.PRESS.truth else "873e38"))
 if back.is_valid():
  var b=button(top,"Назад",go_back)
  b.size_flags_horizontal=Control.SIZE_SHRINK_END
 shell.add_child(HSeparator.new())
 var scroll=ScrollContainer.new()
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 scroll.follow_focus=true
 shell.add_child(scroll)
 cell=VBoxContainer.new()
 cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 cell.add_theme_constant_override("separation",13)
 scroll.add_child(cell)
func go_back():
 if page=="signing":return
 if page=="hud":
  if room.camera.rotation_degrees.distance_to(Vector3(-48,0,0))>0.1 or absf(room.camera.fov-52)>0.1:room.reset()
  else:pause_menu()
 elif back_to.is_valid():back_to.call()
func menu():
 ai.cancel()
 playing=false
 room.reset()
 room.camera.position=Vector3(-0.88,0.79,1.08)
 room.camera.look_at(Vector3(-0.29,0.04,0.05))
 room.camera.fov=49
 clear("menu")
 back_to=Callable()
 var shade=TextureRect.new()
 var gradient=GradientTexture2D.new()
 gradient.gradient=Gradient.new()
 gradient.gradient.colors=PackedColorArray([Color("061c19"),Color("081e1cf9"),Color("091e1c00")])
 gradient.gradient.offsets=PackedFloat32Array([0,0.36,0.81])
 shade.texture=gradient
 shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 place(shade,0,0,1,1)
 cell=VBoxContainer.new()
 place(cell,0.068,0.088,0.428,0.99)
 cell.add_theme_constant_override("separation",10)
 var seal=row(cell)
 var crest=TextureRect.new()
 crest.texture=load(DIR+"landmark.svg")
 crest.modulate=Color(GOLD)
 crest.custom_minimum_size=Vector2(34,34)
 seal.add_child(crest)
 text(seal,"К А Б И Н Е Т    /    0 1",15,GOLD)
 var logo=text(cell,"ONE\nSIGNATURE",63,"f5e9d2",false)
 logo.add_theme_constant_override("line_spacing",-14)
 text(cell,"Одна подпись. Миллионы последствий.",20,GOLD)
 var gap=Control.new()
 gap.custom_minimum_size.y=19
 cell.add_child(gap)
 var data=Store.read_slot("auto")
 button(cell,"Новая игра",func():leader="";new_game(),true)
 button(cell,"Продолжить",func():resume_slot("auto")).disabled=data.is_empty()
 var h=row(cell)
 button(h,"Сохранения",slots)
 button(h,"Настройки",settings)
 h=row(cell)
 button(h,"Об игре",about)
 button(h,"Выход",exit_game)
 if not data.is_empty():text(cell,"%s   /   %s   ·   День %d"%[World.NAMES[data.country],data.leader.left(20),data.day],16,GOLD)
func new_game():
 screen("new","Вступление в должность",menu)
 text(cell,"Выберите страну",24)
 var cards=row(cell)
 for code in config.countries:
  var p=World.read_data("countries/"+code)
  var b=button(cards,p.name+"\n"+p.role,func():selected=code;room.change_flag(code);new_game(),selected==code)
  b.custom_minimum_size.y=152
  var flag_image=load(DIR+code.to_lower()+".svg").get_image()
  flag_image.resize(96,roundi(96/Office.RATIOS[code]))
  b.icon=ImageTexture.create_from_image(flag_image)
  b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
  b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
  b.expand_icon=true
  b.add_theme_constant_override("icon_max_width",76)
  b.add_theme_font_size_override("font_size",18)
 text(cell,World.HOUSE[selected]+"    /    "+"млрд USD"+"    /    Срок полномочий в игре — "+str(int(World.read_data("countries/"+selected).term_years))+" г.",18,GOLD)
 text(cell,"Имя главы государства")
 var edit=LineEdit.new()
 active_input=edit
 edit.max_length=40
 edit.placeholder_text="Имя и фамилия"
 edit.text=leader
 edit.custom_minimum_size.y=65
 edit.add_theme_font_size_override("font_size",24)
 edit.text_changed.connect(func(t):leader=t)
 cell.add_child(edit)
 var note=text(cell,"V4 начинает новую партию. Сохранения 3.1 остаются в старой игре.",19,GOLD)
 button(cell,"Вступить в должность",func():
  if leader.strip_edges().is_empty():note.text="Введите имя";return
  w.start(selected,leader.strip_edges(),randi())
  enter(),true)
func enter():
 ai.cancel()
 playing=true
 room.change_flag(w.s.country)
 draft=""
 hud()
func resume_slot(id:String):
 var data=Store.read_slot(id)
 if not data.is_empty():
  w.restore(data)
  enter()
func slots():
 screen("slots","Сохранения",pause_menu if playing else menu)
 for id in ["auto","1","2","3"]:
  var data=Store.read_slot(id)
  var label="Автосохранение" if id=="auto" else "Слот "+id
  text(cell,label+"   ·   "+("Пусто" if data.is_empty() else "%s · %s · День %d"%[World.NAMES[data.country],data.leader,data.day]+"   ·   %02d:%02d"%[int(data.clock/5),int(data.clock*12)%60]))
  var h=row(cell)
  button(h,"Загрузить",func():resume_slot(id)).disabled=data.is_empty()
  if playing and id!="auto":
   button(h,"Записать",func():
    if data.is_empty():write_slot(id)
    else:confirm("Заменить сохранение?",func():write_slot(id),slots))
func write_slot(id):
 if Store.save(id,w.s):slots()
 else:text(cell,"Недостаточно места")
func confirm(message,yes,no):
 screen("confirm","Подтверждение",no)
 text(cell,message,24)
 button(cell,"Подтвердить",yes,true)
 button(cell,"Отмена",no)
func diagnostics():
 screen("diagnostics","Диагностика",settings)
 var frames=frame_times.duplicate()
 frames.sort()
 var message="Godot %s  /  %s\n%d FPS    ·    p95 %.1f мс\nАнализ %d мс    ·    %s\n%s"%[Engine.get_version_info().string,OS.get_name(),Engine.get_frames_per_second(),frames[int(frames.size()*0.95)] if frames else 0,ai.elapsed,"ARM64" if OS.get_name()=="Android" else "Host",latest]
 if ai.plugin and ai.plugin.has_method("timings"):message+="\n"+ai.plugin.timings()
 message+="\nQwen3 1.7B Q4_K_M · b139949c  /  V4"
 for record in ai.records:message+="\n"+record
 text(cell,message,19)
 button(cell,"Поделиться отчётом",func():
  if ai.plugin and ai.plugin.has_method("shareReport"):ai.plugin.shareReport(message)
  else:DisplayServer.clipboard_set(message),true)
func settings():
 screen("settings","Настройки",pause_menu if playing else menu)
 button(cell,"Графика    /    "+("Полная" if prefs.quality else "Экономичная"),func():prefs.quality=not prefs.quality;apply_settings();settings())
 button(cell,"Уменьшить движение    /    "+("Да" if prefs.reduced else "Нет"),func():prefs.reduced=not prefs.reduced;apply_settings();settings())
 button(cell,"Диагностика",diagnostics)
 button(cell,"Кадры в секунду   ·   "+str(prefs.fps),func():prefs.fps=60 if prefs.fps==30 else 30;apply_settings();settings())
 button(cell,"Звук   ·   "+("вкл" if prefs.sound else "выкл"),func():prefs.sound=not prefs.sound;apply_settings();settings())
 button(cell,"Чувствительность   ·   %.1f"%prefs.sensitivity,func():prefs.sensitivity=0.5 if prefs.sensitivity>=2 else prefs.sensitivity+0.5;apply_settings();settings())
 button(cell,"Размер текста   ·   "+str(prefs.size),func():prefs.size=18 if prefs.size>=24 else prefs.size+3;apply_settings();settings())
 text(cell,"Технические параметры",22,GOLD)
 if ai.plugin:
  button(cell,"Импортировать GGUF с устройства",func():
   importing=ai.plugin.pickModel()
   title_status.text="Проверка файла…" if importing else "Модуль занят")
  title_status=text(cell,"Полный APK содержит модель. В версии Import выберите Qwen3 1.7B Q4_K_M один раз. Файл проверяется по SHA-256.")
 else:text(cell,"На Linux используется локальная сборка llama.cpp.")
func about():
 screen("about","Об игре",menu)
 text(cell,"Управляйте страной из кабинета. Коснитесь документа или выберите «Указ». Проведите пальцем для поворота камеры, сведите два пальца для изменения масштаба.\n\nНа скорости ×1 сутки длятся 30 секунд. Подпись отправляет указ в канцелярию. Анализ идёт в фоне, статус доступен справа внизу.\n\nЭто вымышленная симуляция. Числа и процедуры игровые.")
 button(cell,"Лицензии",licenses)
func licenses():
 screen("licenses","Лицензии",about)
 text(cell,Engine.get_license_text(),17)
 for f in ["telephone","lucide","flags","hands","xr","noto","inter","llama","qwen","font","template","credits"]:
  text(cell,FileAccess.get_file_as_string("res://notices/"+f+".txt"),17)
func pause_menu():
 screen("pause","Пауза",hud)
 button(cell,"Продолжить",hud,true)
 button(cell,"Сохранить или загрузить",slots)
 button(cell,"Настройки",settings)
 button(cell,"Главное меню",func():confirm("Сохранить партию и выйти в меню?",leave,pause_menu))
func leave():
 w.persist()
 if not w.save_error:menu()
 else:text(cell,"Ошибка записи. Игра остаётся открытой.")
func hud():
 if w.s.end!="":ending();return
 clear("hud")
 room.reset()
 var top=PanelContainer.new()
 place(top,0.035,0.025,0.965,0.13)
 top.add_theme_stylebox_override("panel",style("112921ee","997f4f"))
 var h=row(top)
 status=text(h,"",20,CREAM,false)
 for speed in config.speeds:
  var b=button(h,"II" if speed==0 else "×"+str(int(speed)),func():w.s.speed=speed;hud(),speed==w.s.speed)
  b.size_flags_horizontal=Control.SIZE_SHRINK_END
  b.custom_minimum_size.x=73
 inbox=button(h,"Связь",phone)
 inbox.size_flags_horizontal=Control.SIZE_SHRINK_END
 inbox.add_theme_font_size_override("font_size",18)
 var info=button(h,"?",guide)
 info.size_flags_horizontal=Control.SIZE_SHRINK_END
 var menu_button=button(h,"Меню",pause_menu)
 menu_button.size_flags_horizontal=Control.SIZE_SHRINK_END
 ticket=button(ui,"Канцелярия",orders)
 ticket.anchor_left=0.688
 ticket.anchor_right=0.966
 ticket.anchor_top=0.77
 ticket.anchor_bottom=0.86
 ticket.add_theme_font_size_override("font_size",17)
 ticket.clip_text=true
 meter=ProgressBar.new()
 place(meter,0.69,0.852,0.964,0.862)
 meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
 meter.show_percentage=false
 meter.add_theme_stylebox_override("fill",style(GOLD,GOLD,1))
 meter.add_theme_stylebox_override("background",style("163b35","163b35",1))
 for name in ["background","fill"]:
  var st=meter.get_theme_stylebox(name)
  st.content_margin_top=0
  st.content_margin_bottom=0
 var event=PanelContainer.new()
 place(event,0.035,0.89,0.79,0.973)
 event.mouse_filter=Control.MOUSE_FILTER_IGNORE
 event.add_theme_stylebox_override("panel",style("0b231feb","9d824f"))
 var line=text(event,w.s.history[0].text,18,CREAM,false)
 line.clip_text=true
 line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 title_status=line
 var action=button(ui,"Указ",func():room.focus("decree"),true)
 action.anchor_left=0.81
 action.anchor_right=0.965
 action.anchor_top=0.89
 action.anchor_bottom=0.973
 update_clock()
func guide():
 screen("guide","Предметы кабинета",hud)
 var tiles=GridContainer.new()
 tiles.columns=3
 cell.add_child(tiles)
 var names={"decree":"Указ","pen":"Перо","monitor":"Монитор","folder":"Доклады","telephone":"Связь","smartphone":"Herter","globe":"Дипломатия","newspaper":"Газеты","lamp":"Настройки"}
 for k in names:
  var card=button(tiles,names[k],func():hud();room.focus(k))
  var icon=k
  card.icon=load(DIR+"users.svg") if k=="smartphone" else load(DIR+"press_"+icon+".png")
  card.expand_icon=true
  card.add_theme_constant_override("icon_max_width",96)
  card.custom_minimum_size.y=103
 text(cell,"Коснитесь предмета на столе или выберите его здесь. Проведите пальцем, чтобы осмотреть кабинет.",18,GOLD)
func update_clock():
 status.text="%s   ·   %s   ·   %.1f%%"%[w.profile.name,w.stamp(),w.s.metrics.approval]
 var waiting=w.s.proposals.filter(func(p):return p.status in ["open","later"]).size()+w.s.visits.filter(func(v):return v.status in ["open","later","meeting"]).size()
 inbox.text="Связь"+(" · "+str(waiting) if waiting else "")
 var j=w.next_order()
 if not j and w.s.orders:j=w.s.orders[-1]
 meter.visible=not j.is_empty()
 if j:
  var stat=w.STAGES[j.state]
  ticket.text="%s   ·   %s   %d%%"%[j.id,"Повтор" if j.get("again",false) else stat[1],stat[0]]
  meter.value=stat[0]
  if j.state=="active":ticket.text="%s    ·    В силе   100%%"%j.id
 else:ticket.text="Канцелярия"
 room.display.text="Поддержка  %.1f %%\nВВП  %s млрд $\nКазна  %s млрд $"%[w.s.metrics.approval,fmt(w.billions("gdp_index",w.s.metrics)),fmt(w.billions("treasury",w.s.metrics))]
 title_status.text="Ошибка автосохранения" if w.save_error else w.s.history[0].text
 if w.s.jobs.size()>=8 or w.s.deferred:title_status.text="Очередь издательств растёт. Снизьте скорость времени."
 if j and j.state in ["failed","clarification","invalid"]:title_status.text=j.reason
 elif j and j.get("again",false) and j.reason:title_status.text=j.reason
 elif j and j.state=="active" and w.law(j.id).get("media_pending",false):title_status.text=j.id+"    /    "+j.reason
func open_item(id:String):
 if page!="hud":return
 sound("phone" if id=="telephone" else "paper")
 match id:
  "decree","pen":decree()
  "monitor":computer()
  "folder":reports()
  "newspaper":press()
  "smartphone":feed("herter")
  "telephone":phone()
  "globe":world()
  "lamp":settings()
func decree(note:String=""):
 screen("decree","Указ главы государства",hud,true)
 var seal=row(cell)
 var crest=TextureRect.new()
 crest.texture=load(DIR+"landmark.svg")
 crest.modulate=Color("823b2f")
 seal.add_child(crest)
 text(seal,"D-%d    /    %s   ·   %s   ·   %s"%[w.s.next_law+1,w.profile.role,w.s.leader,w.stamp()],20)
 var field=TextEdit.new()
 active_input=field
 field.placeholder_text="Сформулируйте решение своими словами. Укажите адресата, условия и сроки."
 field.text=draft
 field.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
 field.custom_minimum_size.y=166
 field.add_theme_font_size_override("font_size",24)
 cell.add_child(field)
 var counter=text(cell,"%d / 1000"%draft.length(),18)
 field.text_changed.connect(func():
  draft=field.text
  counter.text="%d / 1000"%draft.length())
 var msg=text(cell,note,20,"76362d")
 var h=row(cell)
 button(h,"Отменить",func():draft="";hud())
 button(h,"Подписать",func():
  if page!="decree":return
  if draft.length()>1000:msg.text="Сократите документ до 1000 знаков.";return
  var j=w.submit(draft,"",previous)
  if not j:msg.text="Введите текст указа.";return
  previous=""
  draft=""
  clear("signing")
  sound("pen")
  await room.sign()
  if page=="signing":hud(),true)
func orders():
 screen("orders","Канцелярия",hud)
 if w.s.jobs.size()>=8 or w.s.deferred:text(cell,"Выпуски задерживаются. Снизьте скорость времени.",19,GOLD)
 if not w.s.orders:text(cell,"Указы появятся здесь сразу после подписи.")
 for i in range(w.s.orders.size()-1,-1,-1):
  var j=w.s.orders[i]
  var state=w.STAGES[j.state]
  text(cell,"%s   /   День %d    ·    %s    %d%%"%[j.id,j.day,state[1],state[0]],22,GOLD)
  text(cell,j.original,20)
  if j.reason:text(cell,j.reason,18,"b7cec2")
  var h=row(cell)
  if j.state=="failed":button(h,"Повторить",func():w.restart(j);orders(),true)
  if j.state in ["clarification","failed","invalid"]:
   button(h,"Уточнить",func():draft=j.original;previous=j.id;decree(j.reason))
  if j.state not in ["cancelled","active","invalid"]:
   button(h,"Отозвать",func():ai.revoke(w,j);orders())
  cell.add_child(HSeparator.new())
 button(cell,"Архив указов",laws)
func stack(parent):
 var col=VBoxContainer.new()
 col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 col.add_theme_constant_override("separation",9)
 parent.add_child(col)
 return col
func card(parent,bg="1b353b",edge="39545a",radius=12):
 var frame=PanelContainer.new()
 frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 frame.add_theme_stylebox_override("panel",style(bg,edge,radius))
 parent.add_child(frame)
 return stack(frame)
func picture(parent,path,x,y):
 var pic=TextureRect.new()
 pic.texture=load(DIR+path)
 pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 pic.custom_minimum_size=Vector2(x,y)
 pic.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
 parent.add_child(pic)
 return pic
func fmt(n,sign=false):
 var a=("%.2f"%absf(n)).split(".")
 var integer=a[0]
 var point=integer.length()-3
 while point>0:
  integer=integer.insert(point," ")
  point-=3
 return ("−" if n<0 else ("+" if sign else ""))+integer+","+a[1]
func val(k,m):
 return w.billions(k,m) if k in ["treasury","gdp_index","debt","spending"] else m[k]
func unit(k):
 if k in ["treasury","gdp_index","debt","spending"]:return " млрд $"
 return " %" if k in ["approval","tax_rate","inflation","unemployment"] else ""
func computer():
 screen("pc","Обзор страны    /    "+w.profile.name,hud)
 text(cell,w.stamp()+"    ·    "+w.profile.role+" "+w.s.leader+"    /    Игровые показатели",18,"a8bfc2")
 var h=row(cell)
 var names={"approval":"Поддержка президента","gdp_index":"Годовой ВВП","treasury":"Государственная казна"}
 for k in names:
  var block=card(h)
  text(block,names[k],18,"abd8cf")
  var now=val(k,w.s.metrics)
  text(block,fmt(now)+unit(k),26,"f5efdf")
  if w.s.trend.size()>1:
   var delta=now-val(k,w.s.trend[-2])
   text(block,fmt(delta,true)+(" п. п." if k=="approval" else unit(k))+" за сутки",17,"f4a795" if delta<0 else "85e3bd")
   var graph=preload("res://game/trend.gd").new()
   graph.series=w.s.trend.slice(-30).map(func(m):return val(k,m))
   graph.series[-1]=now
   graph.face=sans
   graph.start_day=w.s.day-graph.series.size()+1
   graph.custom_minimum_size.y=154
   block.add_child(graph)
  else:text(block,"Динамика со второго дня",17,"aabec3")
 var links=row(cell)
 button(links,"Бюджет",details)
 button(links,"Архив указов",laws)
 button(links,"Хронология",history)
 button(links,"Силы",actors)
 button(links,"Мир",world)
func details():
 screen("details","Казначейство    /    За сутки",computer)
 var m=w.s.metrics
 var income=val("gdp_index",m)*m.tax_rate/36500.0
 var expense=val("spending",m)/365.0
 text(cell,"Доходы  %s    /    расходы  %s    /    баланс  %s млрд $"%[fmt(income),fmt(expense),fmt(income-expense,true)],22,GOLD)
 text(cell,"Годовой ВВП и расходы приведены за год. Казна и долг отражают остаток на текущий момент. Без единицы указаны игровые индексы.",18)
 var grid=GridContainer.new()
 grid.columns=2
 cell.add_child(grid)
 for k in w.s.metrics:
  text(card(grid),("ВВП" if k=="gdp_index" else LABELS.get(k,k))+"   ·   "+fmt(val(k,m))+unit(k),18)
func actors():
 screen("actors","Баланс интересов",computer)
 text(cell,"Независимость суда %.0f   /   Поддержка, влияние и ресурсы"%w.s.institutions.independence,19,GOLD)
 for id in w.s.actors:
  var a=w.s.actors[id]
  var line=row(cell)
  text(line,a.name,20)
  var bar=ProgressBar.new()
  bar.value=a.support
  bar.custom_minimum_size.x=240
  line.add_child(bar)
  text(line,"   %.0f  /  %.0f    ·    споров %d"%[a.influence,a.resources,a.conflicts.size()],18,GOLD)

func reports():
 var fresh=w.s.reports.filter(func(r):return not r.read).size()
 screen("reports","Доклады    /    Непрочитанных  %d"%fresh,hud,true)
 var h=row(cell)
 button(h,"Кабинет министров",ministers)
 button(h,"Сводка казначейства",details)
 if not w.s.reports:text(cell,"Входящих пока нет. Министры направят заключения по решениям и недельные сводки.",21)
 for r in w.s.reports:
  var m=w.s.ministers[r.minister]
  var line=row(card(cell,"e9dbbf","baa47c",3))
  picture(line,"portrait%d.png"%m.portrait,80,80)
  var col=stack(line)
  text(col,("Новое   ·   " if not r.read else "")+"День %d    /    "%r.day+m.title+"    ·    "+m.name,17,"873e38")
  text(col,r.topic,24)
  button(line,"Выслушать",func():report_view(r),not r.read).size_flags_horizontal=Control.SIZE_SHRINK_END
func ministers():
 screen("ministers","Кабинет министров    /    "+w.profile.name,reports,true)
 var grid=GridContainer.new()
 grid.columns=2
 cell.add_child(grid)
 for id in w.s.ministers:
  var m=w.s.ministers[id]
  var h=row(card(grid,"e9dbbf","baa47c",3))
  picture(h,"portrait%d.png"%m.portrait,94,94)
  var col=stack(h)
  text(col,m.name,22)
  text(col,m.title,20,"873e38")
  text(col,"Опыт %d    ·    Лояльность %d"%[m.competence,m.loyalty],16)
  text(col,", ".join(m.interests.map(func(k):return LABELS[k])),16)
func report_view(r):
 r.read=true
 w.persist()
 var m=w.s.ministers[r.minister]
 screen("report",m.title+"    /    День %d"%r.day,reports,true)
 var line=row(cell)
 picture(line,"portrait%d.png"%m.portrait,174,174)
 var col=stack(line)
 text(col,m.name,28)
 text(col,r.topic+"    /    "+r.stance,20,"873e38")
 text(col,r.body,23)
 cell.add_child(HSeparator.new())
 text(cell,"Основание    ·    "+w.event(r.event).date,18,"873e38")
 text(cell,w.event(r.event).text,21)
 button(cell,"Отложить",func():r.read=false;w.persist();reports())
func filter_box(hint):
 var edit=LineEdit.new()
 edit.placeholder_text=hint
 edit.clear_button_enabled=true
 edit.custom_minimum_size.y=54
 cell.add_child(edit)
 var list=VBoxContainer.new()
 list.add_theme_constant_override("separation",14)
 cell.add_child(list)
 edit.text_changed.connect(func(q):
  for item in list.get_children():item.visible=q.strip_edges().to_lower() in item.get_meta("query",""))
 return list
func laws():
 screen("laws","Указы и решения",hud)
 if w.s.decrees.is_empty():text(cell,"Подписанных указов пока нет.")
 var list=filter_box("Поиск по номеру, дню, статусу или тексту")
 for d in w.s.decrees:
  var entry=VBoxContainer.new()
  list.add_child(entry)
  var info="%s   ·   День %d   ·   %s"%[d.id,d.created_day,World.STATUS[d.status]]
  entry.set_meta("query",(info+" "+d.raw_text+" "+d.reason).to_lower())
  text(entry,"%s   ·   День %d   ·   %s"%[d.id,d.created_day,World.STATUS[d.status]],23,GOLD)
  text(entry,d.raw_text+"\n"+d.reason)
  text(entry,d.plan.B.cause+"   /   "+d.plan.C.reason,18,"a5ccb6")

  entry.add_child(HSeparator.new())
func history(offset:int=0):
 screen("history","Хронология",ending if w.s.end!="" else hud)
 for e in w.s.history.slice(offset,offset+40):text(cell,e.date+"   ·   "+e.text)
 pages(offset,w.s.history.size(),history)
func pages(offset:int,total:int,fn:Callable):
 var h=row(cell)
 if offset>0:button(h,"Новее",fn.bind(offset-40))
 if total>offset+40:button(h,"Раньше",fn.bind(offset+40))
func phone():
 screen("phone","Приёмная    /    День %d"%w.s.day,hud)
 var count=0
 for p in w.s.proposals:
  if p.status not in ["open","later"]:continue
  count+=1
  var c=card(cell)
  text(c,World.HOUSE[w.s.country]+"    ·    до дня %d"%p.deadline,18,GOLD)
  text(c,p.original_text)
  button(c,"Рассмотреть проект",func():proposal(p))
 for v in w.s.visits:
  if v.status not in ["open","later","meeting"]:continue
  count+=1
  var c=card(cell)
  text(c,("Срочно   /   " if v.priority==2 else "")+v.role+"   ·   "+v.person,20,GOLD)
  text(c,"%s    /    до дня %d    /    пропуск %d п. п."%[v.topic,v.expiry,-v.priority],17)
  var h=row(c)
  button(h,"Принять",func():meeting(v),true)
  button(h,"Позже",func():w.visit(v,"later");hud())
  button(h,"Отказать",func():w.visit(v,"declined");phone())
 if not count:text(cell,"Входящих нет. Секретарь сообщит о новых обращениях.")
 text(cell,"Журнал обращений",22,GOLD)
 var labels={"later":"отложено","meeting":"на приёме","declined":"отказ","heard":"выслушан","expired":"просрочено","study":"направлено в министерство","signed":"подписано","veto":"вето","open":"новое"}
 for item in w.s.visits+w.s.proposals:
  text(cell,"День %d    ·    "%item.get("created_day",item.get("day"))+item.get("person",item.get("original_text"))+"    /    "+labels[item.status],18)
func proposal(p):
 screen("proposal",World.HOUSE[w.s.country],phone,true)
 panel.set_meta("proposal",p.id)
 text(cell,"Проект %s    /    Внесён в день %d"%( [p.id,p.created_day] ),19,"873e38")
 text(cell,p.original_text,29)
 text(cell,p.rationale)
 text(cell,"Срок — до конца дня %d. Пропуск уменьшит поддержку палаты на 1 п. п., вето — на 2 п. п."%p.deadline,18,"873e38")
 var h=row(cell)
 button(h,"Подписать",func():w.resolve(p,"signed");hud(),true)
 button(h,"Вето",func():w.resolve(p,"veto");phone())
 button(h,"Отложить",func():w.resolve(p,"later");hud())
func meeting(v):
 if v.status not in ["open","later","meeting"]:phone();return
 w.visit(v,"meeting")
 screen("meeting","Личный приём",func():w.visit(v,"later");phone(),true)
 room.audience(w.s.ministers[v.portfolio].portrait)
 var h=row(cell)
 picture(h,"portrait%d.png"%w.s.ministers[v.portfolio].portrait,88,88)
 var col=stack(h)
 text(col,v.person,24)
 text(col,v.role+"    /    "+v.topic,18,"873e38")
 text(cell,"«В день %d показатель „%s“ был %s. Сейчас он составляет %s. Прошу поручить ведомству проверить ситуацию»."%[v.day,v.topic,fmt(val(v.metric,{v.metric:v.value}))+unit(v.metric),fmt(val(v.metric,w.s.metrics))+unit(v.metric)],21)
 text(cell,"Ведомство    ·    "+w.s.ministers[v.portfolio].title,18,"873e38")
 button(cell,"Запросить доклад",func():w.visit(v,"study");hud(),true)
 button(cell,"Завершить беседу",func():w.visit(v,"heard");hud())
func world():
 screen("world","Отношения с государствами",hud)
 text(cell,"Для договора, санкций, союза или конфликта укажите страну в тексте указа.",19,GOLD)
 var list=filter_box("Поиск страны или кода")
 for id in w.s.diplomacy:
  var f=w.s.diplomacy[id]
  var h=row(list)
  h.set_meta("query",(World.NAMES[id]+" "+id).to_lower())
  text(h,World.NAMES[id]+"  ·  "+id)
  text(h,"%+d"%f.relations,22,GOLD)
  text(h,MODE[f.mode])
  var b=button(h,"Подробнее",func():country_details(id))
  b.size_flags_horizontal=Control.SIZE_SHRINK_END
func country_details(id):
 var f=w.s.diplomacy[id]
 screen("state",World.NAMES[id]+"    /    "+id,world)
 text(cell,MODE[f.mode]+"    •    Отношения   %+d"%f.relations,26,GOLD)
 text(cell,"Любое решение требует отдельной подписи. Военное противостояние меняет бюджет, здоровье населения и стабильность.",20)
 var actions=GridContainer.new()
 actions.columns=2
 cell.add_child(actions)
 for verb in ["Торговый договор","Заключить союз","Ввести санкции","Заключить мир","Объявить войну"]:
  button(actions,verb,func():draft=verb+" "+id;decree())
 text(cell,"История отношений",24,GOLD)
 var seen=0
 for d in w.s.decrees:
  if d.plan.C.reference==id:
   text(cell,d.id+"   /   "+d.raw_text+"   ·   "+World.STATUS[d.status])
   seen+=1
 if not seen:text(cell,"Решений по этой стране пока нет.")
func press():
 for o in ["truth","whats"]:
  if w.s.media[o]:feed(o);return
 screen("press","Сегодня в печати",hud,true)
 text(cell,"Первый выпуск ещё готовится." if w.s.outlets.truth!="blocked" or w.s.outlets.whats!="blocked" else "Обе редакции закрыты.")
func archive(o,offset=0):
 screen("archive","Подшивка    /    "+World.PRESS[o],func():feed(o),true)
 for p in w.s.media[o].slice(offset,offset+40):
  var entry=card(cell,"ebdfc3","c3ae86",3)
  text(entry,p.event.date+"   ·   "+p.title,22)
  button(entry,"Читать № %03d"%p.event.id,func():feed(o,0,p.event.id))
 pages(offset,w.s.media[o].size(),func(n):archive(o,n))
func social(offset):
 screen("social","Herter    /    Лента",hud)
 if w.s.outlets.herter=="blocked":text(cell,"Публикации приостановлены. Вы читаете архив.",18,GOLD)
 elif not w.s.media.herter:text(cell,"Лента обновится после первых откликов.")
 for p in w.s.media.herter.slice(offset,offset+40):
  var who=w.s.authors[p.who].name
  var c=card(cell,"1b363e","30555b",17)
  var h=row(c)
  var circle=PanelContainer.new()
  h.add_child(circle)
  circle.add_theme_stylebox_override("panel",style(["914d47","357766","57578b","7f6443"][who.hash()%4],"abc7b7",26))
  text(circle,who.left(1),23,"ffffff",false)
  var name=stack(h)
  text(name,who+"    @"+who.to_lower().replace(" ","."),18,"a0edda")
  text(name,"День %d    ·    "%p.get("day",p.event.day)+"Обсуждение события дня %d"%p.event.day,15,"b1c7ce")
  text(c,p.body,21,"f1f5f1")
  text(c,"Нравится  %d     ·     Прочитали  %d"%[p.likes,p.reach],16,"a9c5cc")
  if p.get("reply",""):
   var reply=card(c,"11282f","264448")
   text(reply,w.s.authors[p.commenter].name+"    /    ответ",16,"9cd5c6")
   text(reply,p.reply,18)
 pages(offset,w.s.media.herter.size(),social)
func feed(o:String,offset:int=0,event_id=0):
 if o=="herter":social(offset);return
 var other="whats" if o=="truth" else "truth"
 var tone="873e38" if o=="whats" else "203d35"
 screen("feed",World.PRESS[o],hud,true)
 var h=row(cell)
 button(h,World.PRESS[other],func():feed(other,0,event_id))
 button(h,"Подшивка",func():archive(o))
 if w.s.outlets[o]=="blocked":text(cell,"Редакция закрыта. Доступны прошлые выпуски.",18,tone)
 var issues=w.s.media[o]
 if not issues:text(cell,"В подшивке ещё нет выпусков.");return
 var matches=issues.filter(func(p):return p.event.id==event_id)
 var post=matches[0] if matches else issues[0]
 if event_id and not matches:text(cell,"По этому событию нет статьи. Открыт последний выпуск.",17,tone)
 var e=post.event
 var mark=text(cell,"№ %03d    /    %s    •    %s    /    %s"%[e.id,e.date,w.profile.name,w.s.authors[post.who].name],17,tone)
 if o=="truth":mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 cell.add_child(HSeparator.new())
 var head=text(cell,post.title,33,tone)
 if o=="truth":head.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 else:head.add_theme_font_override("font",sans)
 var columns=row(cell)
 columns.add_theme_constant_override("separation",22)
 var choices={"government":["pen","folder","decree"],"economy":["monitor","telephone","folder"],"science":["lamp","monitor","pen"],"disaster":["telephone","globe","lamp"],"protest":["newspaper","decree","telephone"]}.get(e.kind,["globe","decree","monitor"])
 var image_id=choices[(int(e.id)+int(o=="whats"))%choices.size()]
 var pic=picture(columns,"press_"+image_id+".png",316,222)
 var copy=stack(columns)
 if o=="whats":columns.move_child(pic,1)
 text(copy,e.text,21)
 copy.add_child(HSeparator.new())
 text(copy,"Колонка редакции" if o=="truth" else "Особое мнение",17,tone)
 text(copy,post.body,20)
 text(cell,"Из архива редакции    /    "+{"lamp":"Наука и общество","folder":"Государственные дела","pen":"Подписание документов","newspaper":"Общественное мнение","monitor":"Экономика","telephone":"Связь","decree":"Указы","globe":"Международные отношения"}[image_id],16,tone)
 cell.add_child(HSeparator.new())
 var lower=row(cell)
 var changes=stack(lower)
 text(changes,"Хроника",26,tone)
 text(changes,e.date,18,tone)
 if e.decree:
  var d=w.law(e.decree)
  if d.executable and d.start>d.active_day:text(changes,"Начало исполнения по плану    ·    День %d"%d.start,17,tone)
  text(changes,d.reason,19)
  text(changes,"Прогноз    /    "+d.plan.B.cause,17,tone)
 var n=0
 if e.has("before"):
  for key in e.snapshot:
   var diff=val(key,e.snapshot)-val(key,e.before)
   if abs(diff)<0.005:continue
   n+=1
   text(changes,LABELS[key]+"    "+fmt(diff,true)+(" п. п." if unit(key)==" %" else unit(key)),17)
 if not n:text(changes,"Изменений показателей на момент события не зафиксировано.",18)
 var groups=stack(lower)
 groups.size_flags_stretch_ratio=1.28
 text(groups,"Поддержка по группам",24,tone)
 for key in e.groups:
  var m=e.groups[key]
  var barrow=row(groups)
  text(barrow,w.s.actors[key].name,16)
  var bar=ProgressBar.new()
  bar.show_percentage=false
  bar.custom_minimum_size=Vector2(98,13)
  bar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  barrow.add_child(bar)
  for part in ["background","fill"]:
   var shape=StyleBoxFlat.new()
   shape.bg_color=Color("d4c9ad" if part=="background" else ("ae493b" if m.value<40 else ("bd8421" if m.value<60 else "337455")))
   bar.add_theme_stylebox_override(part,shape)
  bar.value=m.value
  text(barrow,"%d%%   %+.1f п. п."%[roundi(m.value),m.shift],16,tone,false).size_flags_horizontal=Control.SIZE_SHRINK_END
 button(cell,"К столу",hud)
func ending():
 screen("ending",w.s.end,menu)
 text(cell,"%s   ·   %s   ·   %d дней у власти"%[w.profile.name,w.s.leader,w.s.day],24)
 text(cell,"Подписано указов — %d. Поддержка — %.1f%%. Стабильность — %.1f."%[w.s.decrees.size(),w.s.metrics.approval,w.s.metrics.stability])
 for d in w.s.decrees.slice(0,3):text(cell,d.id+"   /   "+d.raw_text.left(74)+"   ·   "+World.STATUS[d.status],19,GOLD)
 button(cell,"Хронология",history)
 button(cell,"Новая игра",func():playing=false;leader="";new_game(),true)
 button(cell,"Главное меню",menu)
func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED:
  paused=true
  if ai.pending:ai.cancel()
  if playing:w.persist()
 elif what==NOTIFICATION_APPLICATION_RESUMED:paused=false
 elif what==NOTIFICATION_WM_GO_BACK_REQUEST:go_back()
func _process(delta:float):
 if paused:return
 if page=="proposal" and not w.s.proposals.any(func(p):return p.get("id")==panel.get_meta("proposal","") and p.status in ["open","later"]):phone()
 if page=="menu" and not prefs.reduced:
  start_cam+=delta
  room.camera.position.x=-0.88+0.036*sin(start_cam*0.28)
 if playing:
  frame_times.append(delta*1000)
  if frame_times.size()>240:frame_times.pop_front()
 if panel and page in ["decree","new"]:
  var keyboard=keyboard_override if keyboard_override else (DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0)
  if is_instance_valid(active_input) and active_input is TextEdit:active_input.custom_minimum_size.y=78 if keyboard>0 else 166
  panel.anchor_bottom=clampf(1.0-float(maxi(0,keyboard))/maxi(1,DisplayServer.window_get_size().y)-0.025,0.34,0.955)
  if keyboard>0 and is_instance_valid(active_input) and active_input.has_focus():cell.get_parent().ensure_control_visible(active_input)
 if importing:
  var state=ai.plugin.poll()
  if state!="":
   importing=false
   if page=="settings" and title_status:title_status.text="Модель проверена" if state=="IMPORTED" else "Импорт не выполнен"
 if playing and not importing and page not in ["pause","settings","confirm","slots","ending"] and not paused:
  ai.tick(w)
  if page not in ["decree","signing"] and w.s.speed>0:w.advance(minf(delta,0.5)*w.s.speed*120.0/config.day_seconds)
  if w.s.end!="":ending()
  elif page=="hud":
   update_clock()
   if w.s.open_news and not room.tween_running():
    var key=w.s.open_news.pop_front()
    for outlet in ["truth","whats"]:
     if w.s.media[outlet].any(func(a):return a.event.id==key):
      feed(outlet,0,key)
      break
func exit_game():
 ambient.stop()
 effects.stop()
 await get_tree().create_timer(0.18).timeout
 get_tree().quit()
func _exit_tree():
 ai.close()
 effects.stop()
 ambient.stop()
 effects.stream=null
 ambient.stream=null
