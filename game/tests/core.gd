extends SceneTree
const Sim=preload("res://scripts/sim.gd")

func _initialize():
	var m=Sim.new()
	m.start_site()
	m.rng.seed=1234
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
	m.start_site()
	m.s.auto=false
	m.rng.seed=123
	assert(not m.install(Vector2i(-8,0),"barracks"))
	assert(not m.staff("rapid"))
	assert(not m.install(Vector2i(4,0),"euclid"))
	assert(not m.acquire("018"))
	var plant=Vector2i(-4,0)
	m.s.speed=3
	m.ops.Services.damage(m,plant,2)
	m.advance(0.5)
	assert(not m.s.rooms[Vector2i(4,0)].powered)
	m.s.speed=1
	m.advance(15)
	assert(m.s.rooms[plant].powered and not m.s.events)
	m.ops.Services.damage(m,plant,3)
	assert(not m.staff("engineer",false))
	m.s.speed=3
	m.advance(4.5)
	assert(m.s.speed==1 and "018" in m.s.events)
	assert("питания" in m.s.events["018"].cause)
	m.advance(4)
	assert(m.s.hot and not m.s.alert)
	assert(not m.Response.command(m,"alert") or not m.controls)
	assert(not m.Roster.hire(m,"engineer",0))
	m.advance(55)
	assert(not m.s.rooms[plant].broken)
	print("PASS power failure, automatic alarm and recovery")
	quit()
