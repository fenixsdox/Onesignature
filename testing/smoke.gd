extends Node
var plugin
var label:=Label.new()
func _ready():
 add_child(label)
 label.add_theme_font_size_override("font_size",26)
 label.size=Vector2(1150,600)
 label.position=Vector2(40,40)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 label.text="Проверка локального анализа…"
 if Engine.has_singleton("LocalAI"):
  plugin=Engine.get_singleton("LocalAI")
  plugin.analyze(FileAccess.get_file_as_string("res://ai/SYSTEM_PROMPT.txt"),"Directory: Что творится=whats. Decree: Запретить газету Что творится",FileAccess.get_file_as_string("res://ai/actions.gbnf"))
 else: label.text="Нет Android-модуля"
func _process(_delta):
 if plugin:
  var s:String=plugin.poll()
  if not s.is_empty():
   label.text=s
   plugin=null
