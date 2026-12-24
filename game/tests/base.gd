extends SceneTree

func _initialize():
	var sim = preload("res://scripts/sim.gd").new()
	for speed in 4:
		sim.s.speed = speed
		var t = sim.s.time
		sim.advance(2)
		assert(is_equal_approx(sim.s.time,t+speed*2))
	var view = preload("res://scripts/view.gd").new()
	view.sim = sim
	view.size = Vector2(960,540)
	var hits = []
	view.tapped.connect(func(p): hits.append(p))
	view.finger(0,Vector2(480,270),true)
	view.finger(0,Vector2(480,270),false)
	assert(hits == [Vector2i.ZERO])
	view.finger(1,Vector2.ZERO,true)
	view.drag(1,Vector2(40,0))
	view.finger(2,Vector2(80,0),true)
	view.drag(2,Vector2(120,0))
	view.finger(1,Vector2.ZERO,false)
	view.finger(2,Vector2.ZERO,false)
	assert(view.zoom > 3 and hits.size() == 1)
	view.free()
	print("PASS base")
	quit()
