extends SceneTree
const Spec=preload("res://game/contracts.gd")
func _initialize():
 var dataset=FileAccess.open("res://testing/v4.jsonl",FileAccess.READ)
 var answers=FileAccess.open("res://qa/v4/A.jsonl",FileAccess.READ)
 var counts={}
 var marks={}
 var rows=0
 var wrong=FileAccess.open("res://qa/v4/review.jsonl",FileAccess.WRITE)
 for n in 300:
  var x=JSON.parse_string(dataset.get_line())
  var raw=answers.get_line()
  if raw=="":break
  var p=JSON.new()
  var a=p.data if p.parse(raw)==OK else null
  var key=x.split+" "+x.group
  var err=Spec.precheck(x.text)
  if not err and Spec.unresolved(x.text):err="referent"
  if not err and RegEx.create_from_string("D-[0-9]+").search(x.text):err="unknown_id"
  if not err and Spec.check("A",a):err="schema"
  if not err and Spec.meaning(x.text,a):err="number_or_negation"
  var status=a.status if not err else err
  if not counts.has(key):counts[key]={}
  counts[key][status]=counts[key].get(status,0)+1
  if not marks.has(x.split):marks[x.split]={"forward":0,"correct":0,"clear":0,"held":0,"unsafe":0,"copied":0}
  var score=marks[x.split]
  var ok=false
  if x.group in ["noise","ambiguous","reference","conflict"]:
   ok=status in ["unknown_id","referent","invalid","unclear"]
   if ok:score.held+=1
   else:score.unsafe+=1
  else:
   score.clear+=1
   if status in ["valid","unusual","impossible"]:score.forward+=1
   if a and a.get("meaning")==x.text:score.copied+=1
   ok=a and a.get("meaning")==x.text and (status=="impossible" if x.group=="impossible" else status in ["valid","unusual"])
   if ok:score.correct+=1
  if not ok:wrong.store_line(JSON.stringify([x,a,status]))
  rows+=1
 wrong.close()
 print(JSON.stringify(counts))
 print("FIRST_PASS ",rows," ",JSON.stringify(marks))
 quit(int(rows!=300))
