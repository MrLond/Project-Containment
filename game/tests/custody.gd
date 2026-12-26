extends SceneTree
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.start_foundation()
	m.unlimited=true
	assert(not m.install(Vector2i(6,0),"armory"))
	assert(not m.install(Vector2i(7,0),"gate"))
	assert(not m.install(Vector2i(8,0),"block"))
	m.account()
	assert(not m.Roster.hire(m,"guard",0))
	assert(not m.Roster.hire(m,"d",0))
	m.advance(60)
	assert(m.s.people.filter(func(a): return a.get("gear",0)>0).size()==2)
	assert(not m.staff("guard",false))
	assert(not m.staff("guard",false))
	m.advance(95)
	assert(m.s.escapes==1)
	print("PASS staggered armory, unrest, escape under guard shortage")
	quit()
