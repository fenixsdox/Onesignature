extends SceneTree
func _initialize():
 var w=preload("res://game/world.gd").new()
 w.auto_save=false
 w.start("RU","Проверка",22)
 var before=w.s.duplicate(true)
 for pair in [["Начать переговоры о союзе с Китаем","союз"],["Снять запрет с Herter","запрет"],["Временно запретить газету Голос истины на 3 дня","запрет"],["Не объявлять войну Японии","война"],["Подготовить проект указа о союзе с Индией","союз"],["Ввести санкции против США на 2 месяца","санкции"]]:
  var a=w.Meaning.normalize(w,pair[0],pair[1])
  print(pair," blocked ",a.is_empty())
  if not a.is_empty() or before!=w.s:quit(1);return
 var correct=w.Meaning.normalize(w,"Снять запрет с Herter","восстановить")
 if correct.get("intent")!="restore_media":quit(1);return
 print("restore supported")
 quit()
