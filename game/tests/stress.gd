extends SceneTree

const Sim = preload("res://scripts/sim.gd")

func world(n,staff):
	var m = Sim.new()
	m.s.cash = 10000000.0
	m.rng.seed = 72613
	for x in range(2,9):
		assert(not m.build(Vector2i(x,0),["safe","safe","gate","euclid","euclid","gate","keter"][x-2]))
	for id in m.C.OBJECTS:
		assert(not m.acquire(id))
	for x in range(-2,-11,-1):
		assert(not m.build(Vector2i(x,0),"lift" if x==-2 else "post"))
	for y in range(1,11):
		if m.cells.size()>=n:
			break
		m.build(Vector2i(-2,y),"lift")
		for dx in [-1,1]:
			for i in 10:
				if m.cells.size()>=n:
					break
				assert(not m.build(Vector2i(-2+dx*(i+1),y),"post"))
	for i in staff-1:
		assert(not m.staff("guard"))
	assert(m.cells.size()==n and m.s.people.size()==staff)
	return m

func _initialize():
	for pair in [[50,100],[100,250],[200,500]]:
		var m = world(pair[0],pair[1])
		m.advance(4.0)
		var timings = []
		var total = 0
		for i in 250:
			var start = Time.get_ticks_usec()
			m.tick()
			var dt = Time.get_ticks_usec()-start
			total += dt
			timings.append(dt)
		timings.sort()
		print(pair," avg us ",total/250.0," p95 ",timings[237]," max ",timings.back())
		m.Raid.launch(m)
		m.advance(m.C.APPROACH-0.1)
		for id in ["871","012","018"]:
			m.Inc.breach(m,id)
		assert(m.s.raiders and m.s.events.size()==3)
		var start = Time.get_ticks_usec()
		m.advance(5.0)
		print("3 events + raid avg us ",(Time.get_ticks_usec()-start)/50.0)
	print("PASS stress")
	quit()
