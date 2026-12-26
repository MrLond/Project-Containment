extends SceneTree
# No direct room placement or budget override. Reproduce the guide as a player.
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.start_foundation()
	m.rng.seed=1234
	for i in 3:
		var p=Vector2i(6+i,0)
		assert(not m.build(p,["research","lab","vault"][i]))
		for step in 480:
			m.tick()
			if p in m.s.rooms: break
		assert(p in m.s.rooms and p not in m.s.projects)
	for i in m.HR.pool(m):
		if m.Roster.profile(m,"science",m.s.candidate+i).clearance==4:
			assert(not m.Roster.hire(m,"science",i))
			break
	assert(m.counts.science==1)
	assert(not m.Foundation.accept(m,"500"))
	for i in 1500:
		m.tick()
		if m.s.get("completed",0): break
	print("First study ",m.s.time," ",m.s.delay," ",m.s.cash)
	assert(m.s.science>0 and m.s.knowledge["500"]==1 and m.s.cash>0)
	var storage=m.locate("500")
	assert(not m.upgrade(storage))
	m.advance(40)
	assert(m.s.rooms[storage].level==2)
	var site=Vector2i(5,0)
	m.ops.Services.damage(m,site,2)
	assert(m.s.rooms[site].broken)
	m.advance(42)
	assert(not m.s.rooms[site].broken and m.s.rooms[site].wear==0)
	assert(m.s.people.any(func(a):return a.role=="engineer" and a.experience>0))
	print("PASS director budget, construction, automatic study, upgrade and repair")
	quit()
