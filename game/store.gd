extends RefCounted
const ROOT="user://saves_world_v4/"
static func parse(raw):
 var parser=JSON.new()
 return parser.data if parser.parse(raw)==OK else null
static func read_slot(slot:String)->Dictionary:
 for ext in [".json",".json.bak"]:
  var path=ROOT+slot+ext
  if not FileAccess.file_exists(path): continue
  var data=parse(FileAccess.get_file_as_string(path))
  if typeof(data)!=TYPE_DICTIONARY or typeof(data.get("body"))!=TYPE_STRING: continue
  if data.body.sha256_text()!=data.get("hash"): continue
  var s=bytes_to_var(Marshalls.base64_to_raw(data.body)) if data.get("binary",false) else parse(data.body)
  if typeof(s)!=TYPE_DICTIONARY or s.get("schema_version")!=4: continue
  if not s.get("country") in ["RU","CN","US","DE"]: continue
  var ok=true
  for k in ["metrics","diplomacy","media","institutions","authors","author_bans","outlets","actors","agenda","ministers"]:
   if typeof(s.get(k))!=TYPE_DICTIONARY: ok=false
  for k in ["decrees","history","pending_events","jobs","deferred","trend","futures","orders","visits","reports","proposals","open_news"]:
   if typeof(s.get(k))!=TYPE_ARRAY: ok=false
  for k in ["clock","day","revision","speed","rng_state","leader","seed","end","event_serial","registry_version"]:
   if not s.has(k): ok=false
  if ok:return s
 return {}

static func save(slot:String,s:Dictionary)->bool:
 var dir=ProjectSettings.globalize_path(ROOT)
 DirAccess.make_dir_recursive_absolute(dir)
 var path=dir.path_join(slot+".json")
 if FileAccess.file_exists(path):
  var header=parse(FileAccess.get_file_as_string(path))
  if header is Dictionary and header.get("body") is String and header.body.sha256_text()==header.get("hash"):
   var value=bytes_to_var(Marshalls.base64_to_raw(header.body)) if header.get("binary",false) else parse(header.body)
   if not value is Dictionary or value.get("schema_version")!=4:return false
 var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if not f:return false
 var body=Marshalls.raw_to_base64(var_to_bytes(s))
 f.store_string(JSON.stringify({"binary":true,"body":body,"hash":body.sha256_text()}))
 f.flush()
 var ok=f.get_error()==OK
 f.close()
 if not ok:return false
 if FileAccess.file_exists(path):
  var old=parse(FileAccess.get_file_as_string(path))
  if old is Dictionary and old.get("body") is String and old.body.sha256_text()==old.get("hash"):
   if DirAccess.rename_absolute(path,path+".bak")!=OK:return false
 return DirAccess.rename_absolute(path+".tmp",path)==OK
