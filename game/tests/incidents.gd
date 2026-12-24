extends SceneTree

func _initialize():
	for id in ["500","914","018","012","871"]:
		var m = preload("res://scripts/sim.gd").new()
		var p = Vector2i(2,0)
		assert(not m.build(p,m.C.OBJECTS[id][0]))
		assert(not m.acquire(id))
		assert(m.Response.command(m,"call"))
		assert(not m.build(Vector2i(-2,0),"control"))
		assert(not m.Response.command(m,"lock",m.s.rooms[p].zone))
		assert(not m.Inc.breach(m,id))
		m.advance(6)
		assert(m.s.events.has(id))
		assert(not m.Response.command(m,"call"))
		m.advance(24)
		assert(m.s.events.is_empty())
		assert(m.locate(id) == p)
		print("PASS incident ",id)
	quit()
