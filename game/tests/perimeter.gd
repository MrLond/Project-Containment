extends SceneTree
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.start_overhaul()
	for key in m.Perimeter.UPGRADES:
		assert(not m.Perimeter.buy(m,key))
		assert(m.Perimeter.buy(m,key))
	assert(m.Relations.signal_event(m,"CI"))
	assert(m.s.raiders[0].approach==m.C.APPROACH+8)
	assert(not m.Response.command(m,"call"))
	assert(m.s.eta==5)
	m.advance(5.1)
	assert(m.s.people.any(func(a): return a.temp))
	print("PASS surface purchase, raid warning, helicopter arrival")
	quit()
