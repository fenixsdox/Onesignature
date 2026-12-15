extends GdUnitTestSuite
const World=preload("res://game/world.gd")
func test_daily_clock():
 var w=World.new()
 w.auto_save=false
 w.start("DE","Тест",12)
 w.advance(120.0)
 assert_int(w.s.day).is_equal(2)
 assert_int(w.s.diplomacy.size()).is_equal(19)
func test_invalid_target():
 var w=World.new()
 w.auto_save=false
 w.start("CN","Тест",42)
 w.commit("Союз","{}",0)
 assert_int(w.s.revision).is_equal(0)
