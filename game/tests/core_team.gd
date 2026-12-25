extends SceneTree
const Sim=preload("res://scripts/sim.gd")
func _initialize():
	var m=Sim.new()
	m.start_site()
	m.rng.seed=1234
	m.s.auto=false
	m.s.science=6
	assert(not m.install(Vector2i(-8,0),"block"))
	assert(not m.Roster.hire(m,"d",1))
	assert(not m.Roster.hire(m,"guard",2))
	assert(not m.build(Vector2i(4,0),"safe",2))
	assert(not m.Foundation.accept(m,"914"))
	m.advance(21)
	assert(m.locate("914")!=m.NONE)
	assert(not m.ops.Research.request(m,"914"))
	var met=false
	var back=false
	for i in 950:
		m.tick()
		if m.s.study and m.s.study.stage in [1,5] and not m.s.study.wounded:
			var t=m.s.study
			var escort=m.ops.people[t.guard]
			for uid in t.members:
				assert(m.ops.people[uid].pos==escort.pos)
			if t.stage==1:
				met=true
			else:
				back=true
		if m.s.reports:
			break
	assert(met and back and m.s.knowledge.get("914")==1)
	assert(not m.s.events)
	print("PASS Core SCP-914 convoy and automatic chamber guard")
	m.start_site()
	m.s.auto=false
	var p=Vector2i(-8,0)
	assert(not m.build(p,"office"))
	m.advance(8)
	var progress=m.s.projects[p].work
	assert(progress>0)
	assert(not m.Response.command(m,"alert"))
	m.advance(6)
	assert(m.s.projects[p].work==progress)
	assert(not m.Response.command(m,"alert"))
	m.advance(20)
	assert(p in m.s.rooms and not m.s.projects)
	assert(not m.Roster.hire(m,"admin",2))
	m.advance(22)
	assert(m.s.people.back().experience>0)
	print("PASS preemption, resumed construction, administration")
	quit()
