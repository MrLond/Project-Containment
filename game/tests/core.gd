extends SceneTree
const Sim=preload("res://scripts/sim.gd")

func _initialize():
	var m=Sim.new()
	m.start_site()
	assert(m.locate("500")!=m.NONE and m.s.people.size()==3)
	assert(not m.Roster.hire(m,"guard",2))
	var g=m.s.people.back()
	assert(g.approach>0 and g.qualification>0)
	m.advance(5)
	assert(g.approach==0 and g.name!="")
	m.s.auto=false
	g.hunger=80
	m.advance(23)
	assert(g.hunger<40)
	print("PASS core roster, arrival and meals")
	m.start_site()
	m.rng.seed=123
	var p=Vector2i(-8,0)
	assert(not m.build(p,"backup"))
	assert(p not in m.s.rooms)
	m.advance(37)
	assert(p in m.s.rooms and m.s.grid.reserve>0)
	assert(m.s.science>=5 and m.s.knowledge["500"]==1)
	assert(not m.upgrade(Vector2i(2,0)))
	assert(not m.build(Vector2i(4,0),"safe",2))
	assert(not m.Foundation.accept(m,"914"))
	m.advance(43)
	assert(m.s.rooms[Vector2i(2,0)].level==2)
	assert(m.locate("914")==Vector2i(4,0))
	print("PASS construction, power, research, upgrade and transfer")
	quit()
