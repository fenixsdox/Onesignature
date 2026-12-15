extends Node
const World=preload("res://game/world.gd")
const Store=preload("res://game/store.gd")
const Office=preload("res://game/office.gd")
const Analysis=preload("res://game/analysis.gd")
const CREAM="eee4ce"
const GOLD="e4c389"
const INK="132c25"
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
 s.set_corner_radius_all(mini(radius,5))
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
 place(shade,0,0,1,1)
 panel=PanelContainer.new()
 var digital=id in ["pc","world","phone","social","diagnostics"]
 var box=style("f2e8d2" if light else ("12252c" if digital else "0e2925fa"),"c4a064" if not digital else "477579",5)
 box.content_margin_left=30
 box.content_margin_right=30
 box.content_margin_top=20
 box.content_margin_bottom=21
 box.shadow_size=20
 box.shadow_color=Color("05070666")
 panel.add_theme_stylebox_override("panel",box)
 if id in ["settings","pause","phone","slots","analysis","diagnostics","confirm","ending"]:place(panel,0.22,0.075,0.78,0.925)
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
 text(top,title,32,"28271e" if paper else ("91d6d1" if digital else GOLD))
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
 elif page=="analysis":cancel_analysis()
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
  b.icon=load(DIR+code.to_lower()+".svg")
  b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
  b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
  b.expand_icon=true
  b.add_theme_constant_override("icon_max_width",76)
  b.add_theme_font_size_override("font_size",18)
 text(cell,World.HOUSE[selected]+"    /    "+World.read_data("countries/"+selected).currency+"    /    Срок полномочий в игре — "+str(int(World.read_data("countries/"+selected).term_years))+" г.",18,GOLD)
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
 var note=text(cell,"Сроки и процедуры условны. События вымышлены.",19,GOLD)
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
 message+="\nQwen3 1.7B Q4_K_M · b139949c  /  V3.1"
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
 text(cell,"Управляйте страной из кабинета. Коснитесь документа или выберите «Указ». Проведите пальцем для поворота камеры, сведите два пальца для изменения масштаба.\n\n120 секунд на скорости ×1 составляют сутки. Во время анализа и чтения документов часы остановлены. Всегда проверяйте распознанные действия.\n\nЭто вымышленная симуляция. Числа и процедуры игровые.")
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
  var b=button(h,"II" if speed==0 else "×"+str(speed),func():w.s.speed=speed;hud(),speed==w.s.speed)
  b.size_flags_horizontal=Control.SIZE_SHRINK_END
  b.custom_minimum_size.x=73
 var info=button(h,"?",guide)
 info.size_flags_horizontal=Control.SIZE_SHRINK_END
 var menu_button=button(h,"Меню",pause_menu)
 menu_button.size_flags_horizontal=Control.SIZE_SHRINK_END
 room.display.text="С В О Д К А   /   "+w.s.country+"\n─────────────\nРейтинг  %.0f%%    •    Казна  %.0f"%[w.s.metrics.approval,w.s.metrics.treasury]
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
 status.text="%s   ·   %s   ·   %.1f%%   ·   %.1f %s"%[w.profile.name,w.stamp(),w.s.metrics.approval,w.s.metrics.treasury,w.profile.currency]
 title_status.text="Ошибка автосохранения" if w.save_error else w.s.history[0].text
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
 text(seal,"D-%d    /    %s   ·   %s   ·   %s"%[w.s.decrees.size()+1,w.profile.role,w.s.leader,w.stamp()],20)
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
 button(h,"На рассмотрение" if note=="" else "Повторить анализ",func():
  if importing:msg.text="Дождитесь проверки модели";return
  if draft.length()>1000:msg.text="Сократите документ до 1000 знаков. Черновик сохранён полностью.";return
  var err=ai.prepare(w,draft)
  if err!="":msg.text=err;return
  screen("analysis","Проверка указа",cancel_analysis)
  text(cell,"КАНЦЕЛЯРИЯ    /    ЧТЕНИЕ ДОКУМЕНТА",16,GOLD)
  text(cell,draft,22)
  status=text(cell,"Чтение документа…",24)
  text(cell,"Подписи пока нет. Можно остановить проверку и вернуться к черновику.",18)
  button(cell,"Отменить анализ",cancel_analysis),true)
func cancel_analysis():
 ai.cancel()
 decree("Анализ отменён. Изменений нет.")
func preview():
 screen("review","Проверьте перед подписью",func():decree(),true)
 text(cell,draft,22)
 cell.add_child(HSeparator.new())
 var p=ai.answer
 var effect=p.B
 var position=p.C
 text(cell,"ТОЛКОВАНИЕ    /    "+p.id,17,"864337")
 text(cell,p.A.meaning,22)
 if p.A.meaning.strip_edges().to_lower()!=draft.strip_edges().to_lower():
  text(cell,"Толкование отличается от исходного текста. Проверьте адресата, сроки и масштаб.",17,"864337")
 if p.A.status=="impossible":text(cell,"Физический эффект недоступен. Документ передадут на правовую оценку. "+effect.cause,20,"864337")
 else:
  var op={"percent":"относительно, %","target":"целевое значение","delta":"изменение в пунктах","daily":"ежедневно, дней "+str(int(effect.days))}[effect.op]
  text(cell,"%s   %.2f → %.2f    /    %s"%[LABELS[effect.metric],w.s.metrics[effect.metric],w.projected(effect),op],21,"305747")
  text(cell,effect.cause+"  •  Расход %.2f %s. Отсрочка %d дн."%[effect.cost,w.profile.currency,effect.delay],18)
  text(cell,"Допущение · "+effect.assumption,18,"694835")
 var route={"vote":World.HOUSE[w.s.country],"court":"Суд","ordinary":"Регистрация"}[w.route(p)]
 text(cell,"%s   %+.1f    /    %s"%[w.s.actors[position.actor].name,position.support,route],20,"74332e")
 text(cell,position.reason,18)
 var others=[]
 var shifts=w.reactions(p)
 for id in shifts:
  if id!=position.actor:others.append("%s %+.1f"%[w.s.actors[id].name,shifts[id]])
 if others:text(cell,"Другие оценки поддержки · "+", ".join(others),17,"694835")
 if position.relation!="none":
  var rel={"repeal":"Отмена","conflict":"Конфликт","block":"Блокировка","restore":"Восстановление","nationalize":"Национализация","resign":"Отставка","peace":"Мир"}.get(position.relation,MODE.get(position.relation,""))
  text(cell,rel+" · "+World.NAMES.get(position.reference,position.reference),21,"74332e")
 text(cell,"Подпись передаёт документ на рассмотрение. Если смысл или прогноз искажён, вернитесь к тексту.",17)
 button(cell,"Подписать",func():
  var prev=w.s.revision
  var result=w.commit(draft,p,ai.revision)
  if prev==w.s.revision:decree(result);return
  ai.record("Подпись · "+result.left(85)+" · ревизия "+str(w.s.revision))
  ai.answer={}
  draft=""
  sound("pen")
  if w.s.end!="":ending();return
  clear("signing")
  await room.sign()
  if page!="signing":return
  screen("result","Квитанция канцелярии",hud,true)
  text(cell,result,26)
  button(cell,"К столу",hud,true),true)
func computer(section="Обзор",metric=""):
 screen("pc","Кабинет   /   "+section,hud)
 var h=row(cell)
 var sections={"Обзор":["approval","treasury","inflation","population_index","stability","freedom"],"Экономика":["gdp_index","treasury","debt","inflation","tax_rate","spending"],"Население":["population_index","living","health","education","unemployment"],"Безопасность":["security","stability"]}
 sections["Институты"]=["government","parliament","opposition","justice","institutions","efficiency","corruption","speech","reputation"]
 sections["Развитие"]=["investment","trade","transport","energy","construction","services","births","deaths","migration"]
 sections["Безопасность"]+=["police","military","intelligence","separatism","crisis","protest","crime"]
 sections["Население"].append("happiness")
 for k in sections:
  if k=="Безопасность":h=row(cell)
  button(h,k,func():computer(k),k==section)
 text(cell,"%s  ·  %s %s  ·  %s"%[w.profile.name,w.profile.role,w.s.leader,w.stamp()],23,GOLD)
 if section=="Экономика":
  text(cell,"Годовой доход %.2f   /   расходы %.2f   %s"%[w.s.metrics.gdp_index*w.s.metrics.tax_rate/100,w.s.metrics.spending,w.profile.currency],18)
 if metric=="":metric=sections[section][0]
 var tiles=GridContainer.new()
 tiles.columns=3
 cell.add_child(tiles)
 var units={"treasury":w.profile.currency,"debt":w.profile.currency,"spending":w.profile.currency,"population_index":"инд.","gdp_index":"инд.","tax_rate":"%","approval":"%","unemployment":"%","inflation":"%"}
 for k in sections[section]:
  var tile=button(tiles,"%s    %.2f"%[LABELS[k],w.s.metrics[k]],func():computer(section,k),k==metric)
  tile.add_theme_font_size_override("font_size",18)
 text(cell,LABELS[metric]+"   ·   "+units.get(metric,"баллы")+"   /   Дневная динамика",19,"96d6c3")
 if w.s.trend.size()>1:
  var graph=preload("res://game/trend.gd").new()
  graph.series=w.s.trend.map(func(m):return m[metric])
  graph.face=sans
  graph.start_day=w.s.day-graph.series.size()+1
  graph.custom_minimum_size.y=154
  cell.add_child(graph)
 else:text(cell,"Для графика нужен ещё один день наблюдений.",19)
 var links=row(cell)
 button(links,"Указы",laws)
 button(links,"Хронология",history)
 button(links,"Отчёты",reports)
 button(links,"Дипломатия",world)
 button(links,"Силы",actors)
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
 screen("reports","Папка министерств",hud,true)
 var m=w.s.metrics
 text(cell,"Бюджет на год",30)
 text(cell,"Доходы %.2f   /   Расходы %.2f   /   Долг %.2f   ·   %s"%[m.gdp_index*m.tax_rate/100,m.spending,m.debt,w.profile.currency])
 text(cell,"Конфиденциально",30)
 text(cell,"%s   ·   Коалиция %+.1f п. п.   ·   Ожидают решения %d\nДней нестабильности подряд — %d"%[World.HOUSE[w.s.country],100*w.s.institutions.coalition,w.s.pending_events.size(),w.s.institutions.unrest])
 button(cell,"Архив указов",laws)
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
  if d.status=="rejected" and d.method=="court" and not d.appeal:
   button(entry,"Обжаловать "+d.id,func():w.appeal(d.id);laws())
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
 screen("phone","Правительственная связь",hud)
 var m=w.s.metrics
 text(cell,"Министр финансов",24,GOLD)
 text(cell,"Казна %.2f. "%m.treasury+("Расходы превышают доходы." if m.spending>m.tax_rate*m.gdp_index/100 else "Доходы покрывают расходы."))
 text(cell,"Министр внутренних дел",24,GOLD)
 text(cell,"Стабильность %.1f. Дней критической нестабильности подряд — %d."%[m.stability,w.s.institutions.unrest])
 text(cell,"Руководитель аппарата",24,GOLD)
 if w.s.pending_events.is_empty():text(cell,"Все обращения рассмотрены.")
 for e in w.s.pending_events:text(cell,e.id+" · "+w.law(e.id).reason)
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
 screen("press","Сегодня в печати",hud,true)
 for o in ["truth","whats"]:
  text(cell,World.PRESS[o],32)
  text(cell,{"open":"Выходит","blocked":"Выпуск приостановлен","state":"Государственное издание"}[w.s.outlets[o]]+"   ·   Выпусков в архиве %d"%w.s.media[o].size())
  button(cell,"Открыть архив",func():feed(o))
func feed(o:String,offset:int=0):
 screen("social" if o=="herter" else "feed",World.PRESS[o],hud if o=="herter" else press,o!="herter")
 if w.s.media[o].is_empty() and w.s.outlets[o]!="blocked":text(cell,"Редакция готовит первый материал. Вернитесь позже.")
 if w.s.outlets[o]=="blocked":text(cell,"Выпуск приостановлен. Доступен архив.")
 for post in w.s.media[o].slice(offset,offset+40):
  var e=post.event
  var who=w.s.authors[post.who]
  var code=int(e.get("id",0))
  if paper:
   var tone="6e3029" if o=="whats" else "234441"
   text(cell,"№ %03d    /    %s    •    %s    /    %s"%[code,e.date,who.name,post.who],17,tone)
   text(cell,post.title,36,tone)
   var columns=row(cell)
   columns.add_theme_constant_override("separation",24)
   var pic=TextureRect.new()
   var pair={"government":["pen","folder"],"economy":["monitor","telephone"],"science":["lamp","monitor"],"disaster":["telephone","globe"],"protest":["newspaper","decree"]}.get(e.kind,["globe","decree"])
   var image_id=pair[0 if o=="truth" else 1]
   if "D-" in e.text:image_id=["decree","folder","pen","monitor","telephone","globe"][(code+int(o=="whats"))%6]
   pic.texture=load(DIR+"press_"+image_id+".png")
   pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
   pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
   pic.custom_minimum_size=Vector2(360,248)
   columns.add_child(pic)
   var copy=VBoxContainer.new()
   copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   columns.add_child(copy)
   text(copy,e.text,24)
   copy.add_child(HSeparator.new())
   text(copy,"Мнение редакции",16,tone)
   text(copy,post.body,21)
   if e.has("snapshot"):text(copy,"Казна %.1f   ·   Стабильность %.1f"%[e.snapshot.treasury,e.snapshot.stability],17,tone)
  else:
   var head=row(cell)
   var circle=PanelContainer.new()
   var shape=style(["935643","336961","475678"][who.name.hash()%3],"bdc7a6")
   shape.set_corner_radius_all(26)
   circle.add_theme_stylebox_override("panel",shape)
   head.add_child(circle)
   text(circle,who.name.left(1),24,CREAM,false)
   text(head,who.name+"    /    "+post.who+"\n"+e.date,17,"97d7c6")
   text(cell,e.text,21)
   text(cell,"«"+post.body+"»",19)
   text(cell,"Нравится  "+str(post.likes)+"    Прочитали "+str(post.reach)+"     •     "+post.title,16,GOLD)
  cell.add_child(HSeparator.new())
 pages(offset,w.s.media[o].size(),func(n):feed(o,n))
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
  if page=="analysis":cancel_analysis()
  elif ai.pending:ai.cancel()
  if playing:w.persist()
 elif what==NOTIFICATION_APPLICATION_RESUMED:paused=false
 elif what==NOTIFICATION_WM_GO_BACK_REQUEST:go_back()
func _process(delta:float):
 if paused:return
 if page=="menu" and not prefs.reduced:
  start_cam+=delta
  room.camera.position.x=-0.88+0.036*sin(start_cam*0.28)
 if page!="analysis":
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
 if page=="analysis":
  status.text=ai.LABEL.get(ai.stage,"Проверка")+"   ·   %d с"%int((Time.get_ticks_msec()-ai.started)/1000.0)
  var result=ai.poll(w)
  if result=="review":preview()
  elif result!="":latest=result;ai.record(result.left(70));decree(result)
 if playing and not importing and page not in ["analysis","review","signing","decree","settings","slots","ending"] and not paused:ai.background(w)
 if page=="hud" and playing:
  w.advance(minf(delta,0.25)*w.s.speed*120.0/config.day_seconds)
  if w.s.end!="":ending()
  else:update_clock()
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
