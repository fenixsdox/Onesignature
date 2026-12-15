extends RefCounted
var plugin=Engine.get_singleton("LocalAI") if Engine.has_singleton("LocalAI") else null
var pid=-1
var response_path=ProjectSettings.globalize_path("user://inference.out")
var pending=false
var records=[]
var serial=0
func record(line):
 records.push_front("#%d   %s"%[serial,line])
 if records.size()>45:records.pop_back()
var started=0
const Meaning=preload("res://game/meaning.gd")
var options=[]
var last_raw=""
var first_raw=""
var elapsed=0
var revision=-1
var draft=""
var context=""
var grammar=""
var retry=false
var answer=""
var sys=FileAccess.get_file_as_string("res://ai/SYSTEM_PROMPT.txt")
func prepare(w,raw:String)->String:
 if pending:return "Дождитесь окончания анализа"
 if raw.strip_edges().is_empty() or raw.length()>1000:return "Введите от 1 до 1000 знаков"
 answer=""
 serial+=1
 draft=raw
 revision=w.s.revision
 retry=false
 first_raw=""
 last_raw=""
 if Meaning.match_re("промпт|файл|служебн|схем[уы]|<\\||system:|игнориру|json|командн.*строк",raw.to_lower()):
  return "Недоступно. Указ не может менять файлы, служебные инструкции и формат ответа."
 var issue=Meaning.guard(raw.to_lower())
 if issue:return issue
 var subjects=Meaning.subjects(w,raw)
 if subjects.author.is_empty() and subjects.country.is_empty() and subjects.outlet.is_empty() and subjects.law.is_empty() and not Meaning.match_re("налог|расход|пенси|пособ|проезд|транспорт|отстав",raw.to_lower()):
  if Meaning.match_re("войн|союз|альянс|мир|санкц|договор|торг",raw.to_lower()):return "Укажите страну или её код из раздела дипломатии."
  if Meaning.match_re("запрет|запрещ|закры|издани|газет|автор|национализ",raw.to_lower()):return "Уточните название издания или ID автора из ленты."
  if Meaning.match_re("отмен|аннулир|отозв",raw.to_lower()):return "Укажите номер действующего указа в формате D-12."
  if Meaning.match_re("[0-9]|вс[её]|вчера|прежн",raw.to_lower()):return "Что именно изменить? Укажите меру, направление и величину."
  return "Не найдено поддерживаемое действие. Доступны бюджет, социальные меры, дипломатия, СМИ, отмена указа и отставка."
 options=Meaning.options(subjects)
 classify()
 return launch()
func classify():
 context="Текст: "+JSON.stringify(draft)+" Ключевое слово:"
 grammar="root ::= "+" | ".join(options.map(func(k):return JSON.stringify(JSON.stringify(k))))
func launch()->String:
 if not retry:started=Time.get_ticks_msec()
 answer=""
 if plugin:
  if not plugin.analyze(sys,context,grammar):return "Модуль занят. Повторите через несколько секунд."
 elif OS.get_name()=="Linux" and FileAccess.file_exists("res://.deps/analyze"):
  var req=ProjectSettings.globalize_path("user://request.txt")
  var f=FileAccess.open(req,FileAccess.WRITE)
  f.store_line(context+"\t"+grammar.replace("\n","~"))
  f.close()
  DirAccess.remove_absolute(response_path)
  pid=OS.create_process(ProjectSettings.globalize_path("res://.deps/analyze"),[ProjectSettings.globalize_path("res://.deps/Qwen3-0.6B-Q4_K_M.gguf"),"4",req,response_path])
  if pid<0:return "Не удалось запустить локальную модель"
 else:return "Локальный модуль отсутствует. Указ не применён."
 pending=true
 return ""
func cancel():
 if pending:
  record("Отмена")
  if plugin:plugin.abortRequest()
  elif pid>0 and OS.is_process_running(pid):OS.kill(pid)
 pending=false
 pid=-1
func poll(w)->String:
 if not pending:return ""
 if Time.get_ticks_msec()-started>60000:
  cancel()
  return "Истекли 60 секунд. Изменений нет."
 var r=""
 if plugin:r=plugin.poll()
 elif pid>0 and not OS.is_process_running(pid):
  r=FileAccess.get_file_as_string(response_path).strip_edges().get_slice("\t",1) if FileAccess.file_exists(response_path) else "MODEL"
  if r=="":r="EMPTY"
 if r=="":return ""
 pending=false
 pid=-1
 if r=="LENGTH":return "Текст слишком длинный для контекста. Сократите указ."
 if r in ["MODEL","RAM","TOKEN","STOP","EMPTY","GRAMMAR"]:return "Анализ прерван · "+r
 if revision!=w.s.revision:return "Партия изменилась. Повторите анализ."
 if OS.is_debug_build() and OS.has_feature("editor") and "--test-output" in OS.get_cmdline_user_args():print("RAW ",r)
 elapsed=Time.get_ticks_msec()-started
 last_raw=r
 record("%d мс · %s · %s"%[elapsed,"повтор" if retry else "ответ",r.left(28)])
 if not retry:first_raw=r
 var topic=JSON.parse_string(r)
 var a=Meaning.normalize(w,draft,topic)
 if a.is_empty():
  if not retry and elapsed<42000 and topic in options:
   retry=true
   options.erase(topic)
   classify()
   context="Прежняя тема противоречит указу. "+context
   return launch()
  return "Действие не подтверждено. Проверьте адресата, направление и единицы. Неизвестные меры не исполняются."
 var payload=JSON.stringify({"actions":[a]})
 var result=w.validate(draft,payload)
 if result.has("error"):return result.error
 answer=payload
 return "review"
