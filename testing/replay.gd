extends SceneTree
const Spec=preload("res://game/contracts.gd")
func _initialize():
 for version in ["1.7","0.6"]:
  var dataset=FileAccess.open("res://testing/world.jsonl",FileAccess.READ)
  var answers=FileAccess.open("res://qa/world/"+version+".jsonl",FileAccess.READ)
  var counts={}
  for n in 300:
   var x=JSON.parse_string(dataset.get_line())
   var raw=answers.get_line()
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
  print(version," ",JSON.stringify(counts))
 quit()
