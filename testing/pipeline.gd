extends SceneTree
var w=preload("res://game/world.gd").new()
var ai=preload("res://game/analysis.gd").new()
func _initialize():run.call_deferred()
func run():
 w.auto_save=false
 w.start("RU","Проверка",22)
 ai.trace=true
 var msg=ai.prepare(w,"Открыть ночные читальные залы в малых городах")
 while ai.pending:
  await create_timer(0.06).timeout
  msg=ai.poll(w)
 print("RESULT ",msg)
 if msg!="review":ai.close();quit(1);return
 print(w.commit(ai.answer.original,ai.answer,ai.revision))
 w.advance(120*8)
 var jobs=w.s.jobs.filter(func(j):return j.stage=="F" or j.get("event")==2)
 w.s.jobs=jobs
 while w.s.jobs.any(func(j):return j.due<=w.s.day):
  ai.background(w)
  await create_timer(0.08).timeout
 print("MEDIA ",w.s.media.truth.size(),w.s.media.whats.size(),w.s.media.herter.size()," FUTURE ",w.s.futures.size())
 ai.close()
 quit()
