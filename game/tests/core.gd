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
	quit()
