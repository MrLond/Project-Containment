extends SceneTree
const Sim=preload("res://scripts/sim.gd")

func site(id):
	var m=Sim.new()
	m.rng.seed=52
	m.s.cash=130000
	for k in ["lab","block","clinic","shop","control","shelter","barracks"]:
		assert(not m.build(Vector2i(1-m.cells.size(),0),k))
	for role in ["science","science","doctor","engineer","guard","mtf","d"]:
		assert(not m.staff(role))
	assert(not m.build(Vector2i(2,0),m.C.OBJECTS[id][0]))
	assert(not m.acquire(id))
	return m

func _initialize():
	for id in Sim.C.OBJECTS:
		var m=site(id)
		if id=="871":
			m.rng.seed=56
			m.advance(70)
			assert(m.s.audit.get("Эксперимент",0)==1 and m.s.violations==0)
			assert(not m.staff("d"))
			assert(m.counts.d==1)
			m=site(id)
			m.rng.seed=85
		m.advance(70)
		print(id,"  ",m.s.reports," ",m.s.get("delay",""))
		assert(m.s.points.get(id,0)>0)
	var m=site("914")
	m.advance(15)
	assert(m.s.study)
	m.ops.Services.damage(m,Vector2i(-2,0),2)
	m.advance(0.5)
	assert(not m.s.study and m.s.failed==1)
	m.advance(30)
	assert(not m.s.rooms[Vector2i(-2,0)].broken)
	assert(not m.Response.command(m,"local","lab"))
	m.advance(16)
	for a in m.s.people:
		if a.role=="science":
			assert(m.s.rooms[a.pos].kind=="shelter")
	assert(not m.Response.command(m,"local","lab"))
	for i in 4:
		assert(not m.staff("guard"))
	m.advance(650)
	assert(not m.s.end and m.s.completed>2)
	assert(m.s.log.size()<=60 and m.s.reports.size()<=30)
	print("PASS extended site day ",m.day()," reports ",m.s.completed)
	quit()
