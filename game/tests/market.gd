extends SceneTree
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.start_foundation()
	m.rng.seed=1228
	m.s.auto=false
	assert(not m.install(Vector2i(-6,0),"isd"))
	m.account()
	assert(not m.Roster.hire(m,"isd",0))
	m.advance(120)
	var trust=m.s.trust
	assert(not m.Relations.buy(m,"500"))
	m.advance(2)
	assert(m.s.trust==trust)
	assert(not m.install(Vector2i(6,0),"vault"))
	m.advance(2)
	assert(m.locate("500")!=m.NONE and m.s.trust==trust+3)
	assert(not m.Relations.sell(m,"500"))
	m.advance(12)
	assert(m.locate("500")==m.NONE)
	assert(not m.Relations.buy(m,"500"))
	m.advance(2)
	assert(m.s.trust==trust+3)
	m.advance(55)
	print("O5 ",m.s.trust)
	assert(m.s.trust<trust-15)
	print("PASS MC&D deferred payment, O5 credit once, delayed detection")
	quit()
