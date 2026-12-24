extends SceneTree

func _initialize():
	var m = preload("res://scripts/sim.gd").new()
	var p = Vector2i(2,0)
	assert(not m.build(p,"safe") and not m.acquire("500"))
	assert(not m.build(Vector2i(-2,0),"lift"))
	assert(not m.build(Vector2i(-2,1),"lift"))
	assert(not m.build(Vector2i(-1,1),"lab"))
	assert(not m.staff("science"))
	assert(m.step(Vector2i(-1,1),p)==Vector2i(-2,1))
	assert(m.step(Vector2i(-2,1),p)==Vector2i(-2,0))
	m.rng.seed=42
	for i in 260:
		m.advance(0.1)
		if m.research>0:
			break
	assert(m.research > 0)
	m.s.locked[m.s.rooms[p].zone] = true
	m.rebuild()
	m.account()
	assert(m.step(Vector2i.ZERO,p)==m.NONE and m.step(Vector2i.ZERO,p,true)!=m.NONE and m.research==0)
	print("PASS work/navigation")
	quit()
