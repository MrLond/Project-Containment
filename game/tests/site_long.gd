extends SceneTree
const Save=preload("res://scripts/save.gd")
const SLOT="res://../.tools/long2.bin"
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.start_foundation()
	m.rng.seed=912
	var orders=m.Planning
	var point=Vector2i(6,0)
	assert(not orders.draft(m,point,"lab",2,1))
	m.advance(3)
	assert(Save.write(m.s,SLOT))
	var invalid=m.s.duplicate(true)
	invalid.people.append(invalid.people.front().duplicate(true))
	assert(not Save.write(invalid,SLOT))
	assert(Save.restore(SLOT).people.size()==4)
	invalid=m.s.duplicate(true)
	invalid.rooms[point-Vector2i.RIGHT].parent=point
	assert(not Save.write(invalid,SLOT))
	var stock=m.s.stock.duplicate()
	var spent=m.s.purchases
	m.restore(Save.restore(SLOT))
	assert(m.s.stock==stock and m.s.purchases==spent and point in m.s.plans)
	assert(not orders.activate(m,[point]))
	m.advance(30)
	assert(point in m.s.rooms)
	for i in 30:
		m.advance(60)
		var ids={}
		for a in m.s.people:
			assert(a.pos in m.links and a.next in m.links and a.id not in ids)
			ids[a.id]=true
		assert(ids.size()==4 and not m.s.end)
		for key in m.s.stock: assert(m.s.stock[key]>=0)
	print("PASS 30 days, occupied routes, employees, draft and deliveries")
	quit()
