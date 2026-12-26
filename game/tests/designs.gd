extends SceneTree
const Sim=preload("res://scripts/sim.gd")
func _initialize():
	for id in ["012","018","871"]:
		var m=Sim.new()
		m.start_foundation()
		m.unlimited=true
		m.s.auto=false
		m.rng.seed=74 if id!="012" else 101
		for row in [[6,0,"research"],[7,0,"lab"],[8,0,"control"],[9,0,"clinic"],[10,0,"medical"],[11,0,"gate"],[12,0,"block"],[13,0,"canteen"],[14,0,"gate"],[3,1,"dorm"],[4,1,"generator"],[5,1,"generator"]]:
			assert(not m.install(Vector2i(row[0],row[1]),row[2]))
		m.Infra.power(m)
		m.account()
		for k in ["science","science","guard","doctor","d","d"]:
			assert(not m.Roster.hire(m,k,0))
		var design=m.Site.DESIGN[id]
		var p=Vector2i(15,0)
		assert(not m.build(p,design[1],design[2],design[3]))
		m.advance(40)
		assert(m.acquire(id,p))
		if design[4]>1:
			assert(not m.Planning.change(m,p,"strength"))
			m.advance(28)
		assert(not m.Planning.change(m,p,design[5]))
		m.advance(35)
		assert(not m.acquire(id,p))
		assert(not m.ops.Research.request(m,id))
		for i in 1600:
			m.tick()
			if m.s.get("completed",0): break
			if m.s.reports and not m.s.study and not m.s.raiders and not m.s.events and m.s.time>m.s.retry:
				m.ops.Research.request(m,id)
		print(id," ",m.s.log.slice(0,3),m.s.delay," ",m.s.study," ",m.s.time)
		assert(m.s.knowledge.get(id)==1)
		if id=="012":
			assert(not m.ops.Research.request(m,id))
			assert(m.Relations.signal_event(m,"SH"))
			for pos in [Vector2i(3,1),Vector2i(4,1),Vector2i(5,1)]: m.ops.Services.damage(m,pos,2)
			m.advance(1)
			assert(m.Relations.signal_event(m,"GOC"))
	print("PASS projects and procedures 012/018/871, SH and GOC")
	quit()
