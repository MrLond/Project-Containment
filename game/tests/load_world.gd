extends RefCounted

const Sim = preload("res://scripts/sim.gd")

static func world(n,staff):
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
