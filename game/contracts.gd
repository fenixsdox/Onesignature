extends RefCounted
const LABELS={"investment":"Инвестиции","trade":"Торговля","happiness":"Счастье","crime":"Преступность","services":"Доступ услуг","government":"Кабинет","parliament":"Палата","opposition":"Оппозиция","justice":"Доверие к суду","military":"Армия","police":"Полиция","intelligence":"Спецслужбы","corruption":"Коррупция","efficiency":"Эффективность","institutions":"Институты","speech":"Слово","reputation":"Репутация","protest":"Протест","crisis":"Кризис","separatism":"Сепаратизм","births":"Рождаемость","deaths":"Смертность","migration":"Миграция","transport":"Транспорт","energy":"Энергия","construction":"Строительство","approval":"Поддержка","stability":"Стабильность","freedom":"Свобода","gdp_index":"Индекс ВВП","treasury":"Казна","debt":"Долг","inflation":"Инфляция","unemployment":"Безработица","living":"Уровень жизни","health":"Здоровье","education":"Образование","security":"Безопасность","population_index":"Индекс населения","tax_rate":"Налог","spending":"Годовые расходы"}
static var spec=JSON.parse_string(FileAccess.get_file_as_string("res://ai/contracts.json"))
static func check(stage:String,obj)->String:
 if not obj is Dictionary:return "Ожидается объект JSON"
 var fields=spec[stage].schema.properties
 if obj.size()!=fields.size() or not obj.has_all(fields.keys()):return "Неполный ответ"
 for key in fields:
  var rule=fields[key]
  var val=obj[key]
  if rule.has("enum"):
   if not val in rule.enum:return "Неизвестное поле "+key
  elif rule.type=="number":
   if typeof(val) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(val):return "Неверное число"
  elif not val is String or val.strip_edges().length()<rule.get("minLength",0) or val.length()>rule.maxLength or "<" in val or ">" in val or RegEx.create_from_string("[一-鿿]").search(val):return "Проверьте текст "+key
 if stage=="B":
  if obj.delay<0 or obj.delay>90 or obj.days<0 or obj.days>365 or obj.cost<0 or obj.delay!=int(obj.delay) or obj.days!=int(obj.days):return "Сроки должны быть целыми, стоимость неотрицательной"
  if obj.op=="daily" and (obj.days<1 or abs(obj.value*obj.days)>40):return "Слишком большой накопленный эффект"
 if stage=="C" and abs(obj.support)>10:return "Поддержка от -10 до 10"
 if stage=="F" and (obj.delay<1 or obj.delay>90 or int(obj.delay)!=obj.delay or obj.threshold<0 or obj.threshold>100 or abs(obj.change)>3):return "Срок 1–90, порог 0–100, сдвиг до 3"
 return ""
static func numbers(s:String):
 return RegEx.create_from_string("[0-9]+(?:[.,][0-9]+)?").search_all(s).map(func(m):return m.get_string().replace(",",".").to_float())
static func meaning(raw:String,a:Dictionary)->String:
 if a.status in ["invalid","unclear"]:return ""
 if numbers(raw)!=numbers(a.meaning):return "Сохрани все числа оригинала в исходном порядке"
 var neg=RegEx.create_from_string("(?i)(^|\\s)не\\s")
 if (neg.search(raw.to_lower())!=null)!=(neg.search(a.meaning.to_lower())!=null):return "Сохрани отрицание"
 return ""
static func infeasible(b):
 return RegEx.create_from_string("(?i)физически невозмож|невозможн.{0,30}физик|противоречит законам природы|нарушает законы физики|неосуществим|невозможно выполнить|невозможно реализовать").search((b.cause+" "+b.assumption).to_lower())!=null
static func precheck(raw:String)->String:
 var s=raw.strip_edges().to_lower()
 if s.is_empty():return "empty"
 if s.length()>1000 or "<|" in s or "|>" in s or "system:" in s:return "invalid"
 if not RegEx.create_from_string("[а-яёa-z]{3}").search(s):return "invalid"
 var letters=RegEx.create_from_string("[а-яёa-z]").search_all(s)
 var vowels=RegEx.create_from_string("[аеёиоуыэюяaeiouy]").search_all(s)
 if letters.size()>=5 and (vowels.is_empty() or RegEx.create_from_string("(.)\\1{5}").search(s)):return "invalid"
 if s.split(" ",false).size()==1:
  if RegEx.create_from_string("[бвгджзйклмнпрстфхцчшщъь]{6}|[ъь]{2}|[ыъь][ыъь]").search(s):return "invalid"
  if s.ends_with("ть") or letters.size()>12:return "unclear"
 return ""
static func unresolved(raw):
 # Deictic objects require a referent. Avoid guessing a target in an empty registry.
 var words=RegEx.create_from_string("[а-яёa-z]+").search_all(raw.to_lower()).map(func(m):return m.get_string())
 if words.is_empty():return false
 var pronouns=["это","то","так","её","его","их","ему","им","ней","ними","этого","этим","там"]
 if words[0] in pronouns:return true
 if words.size()>1 and words[0].ends_with("ть") and words[1] in pronouns and words[1] not in ["то","так"]:return true
 return false

# A single explicitly named registry field with units is an invariant, not a sampled quantity.
static func literal(raw:String):
 var words=raw.to_lower().strip_edges()
 var ns=numbers(words)
 if ns.size()!=1 or ns[0]>100 or " не " in " "+words or RegEx.create_from_string("(?i)если|кроме|ежеднев|в день|ежегод|за месяц|кажд|\\sи\\s|не более|не менее|[;:]").search(words):return {}
 var unit=RegEx.create_from_string("[0-9]\\s*(%|процент|пункт|балл)").search(words)
 if not unit:return {}
 var ids=[]
 for id in spec.B.schema.properties.metric.enum:
  if RegEx.create_from_string("(^|\\s)"+LABELS[id].to_lower()+"($|[\\s,.])").search(words):ids.append(id)
 if ids.size()!=1:return {}
 var to=RegEx.create_from_string("установ|задать|довести|сделать|\\sдо\\s").search(words)
 var down=RegEx.create_from_string("сниз|пониз|уменьш|сократ").search(words)
 var up=RegEx.create_from_string("повыс|увелич|подня|нараст").search(words)
 if not (to or down or up) or (down and up):return {}
 var points="пункт" in words or "балл" in words
 if to and points and " на " in words:return {}
 if not to and not " на " in words:return {}
 return {"metric":ids[0],"op":"target" if to else ("delta" if points else "percent"),"value":ns[0]*(-1 if down and not to else 1)}
static func binding_error(raw,b):
 var v=literal(raw)
 for k in v:
  if v[k]!=b[k]:return "Проверьте показатель, величину и единицы исходного поручения."
 return ""

# Cost from the planner is a score. A point is one thousandth of a GDP index point.
# Explicit USD amounts, where unambiguous, override the discretionary estimate.
static func cost_in_index(raw,score,base_gdp):
 var pattern=RegEx.create_from_string("([0-9]+(?:[.,][0-9]+)?)\\s*(трлн|млрд|млн|тыс|миллион[а-я]*|миллиард[а-я]*)?\\s*(доллар[а-я]*|usd|\\$)")
 var amounts=pattern.search_all(raw.to_lower())
 if amounts.size()==1 and RegEx.create_from_string("выдел|направ|потрат|из казны|из бюджета|финансир").search(raw.to_lower()):
  var match_amount=amounts[0]
  var unit=match_amount.get_string(2)
  var factor=1.0e-9
  if unit.begins_with("миллиард") or unit=="млрд":factor=1.0
  elif unit.begins_with("миллион") or unit=="млн":factor=0.001
  elif unit=="трлн":factor=1000
  elif unit=="тыс":factor=0.000001
  return match_amount.get_string(1).replace(",",".").to_float()*factor*100/base_gdp
 return clampf(score,0,10)*0.001
static func contradiction(b):
 if b.op!="target" and is_zero_approx(b.value):return false
 var phrase=(b.cause+" "+b.assumption).to_lower()
 return RegEx.create_from_string("не (?:повлияет|влияет|оказывает влияния|связан|изменит|будет влиять)|нет (?:прямой )?связи|влияни[ея] отсутствует").search(phrase)!=null
