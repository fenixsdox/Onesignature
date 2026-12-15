extends SceneTree
var w=preload("res://game/world.gd").new()
var ai=preload("res://game/analysis.gd").new()
func _initialize():run.call_deferred()
func run():
 w.auto_save=false
 w.start("RU","Проверка",17)
 ai.trace=true
 var rate=OS.get_environment("RATE").to_int()
 var start=Time.get_ticks_msec()
 var last=start
 var peak=0
 var ticks=0
 while w.s.day<=30:
  await create_timer(0.08).timeout
  var now=Time.get_ticks_msec()
  var d=w.s.day
  w.advance(float(now-last)*rate*4/1000.0)
  last=now
  ai.tick(w)
  ticks+=1
  peak=maxi(peak,w.s.jobs.size())
  if w.s.day!=d:print("DAY ",w.s.day," ms ",now-start," jobs ",w.s.jobs.size()," posts ",w.s.media.herter.size()," news ",w.s.media.truth.size()+w.s.media.whats.size()," proposals ",w.s.proposals.size()," visits ",w.s.visits.size()," reports ",w.s.reports.size())
 print("PEAK ",peak," ticks ",ticks," elapsed ",last-start)
 for p in w.s.proposals:print("PROJECT ",p.created_day," ",p.original_text)
 for p in w.s.media.herter.slice(0,5):print("POST ",p.day," ",p.body)
 ai.close()
 quit()
