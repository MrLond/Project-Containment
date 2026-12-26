extends SceneTree
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.start_foundation()
	m.unlimited=true
	m.rng.seed=71
	for k in ["isd","raisa","archive"]:
		assert(not m.install(Vector2i(m.cells.size()-11,0),k))
	m.account()
	assert(not m.Roster.hire(m,"isd",0))
	assert(not m.Roster.hire(m,"raisa",0))
	m.advance(35)
	assert(m.s.screens)
	var floor_value=m.s.permanent
	assert(not m.demolish(Vector2i(8,0)))
	m.advance(1)
	assert(floor_value>0 and m.s.permanent>=floor_value)
	m.s.escapes+=1
	m.advance(1)
	var high=m.s.temporary
	m.advance(12)
	assert(high>0 and m.s.temporary<high)
	m.start_foundation()
	m.unlimited=true
	for kind in ["isd","dorm","holding","interrogation"]:
		assert(not m.install(Vector2i(m.cells.size()-11,0),kind))
	m.account()
	m.rng.seed=71
	assert(not m.Roster.hire(m,"isd",0))
	for seed_value in range(1,500):
		m.rng.seed=seed_value
		m.s.cohort.clear()
		m.Intel.meet(m)
		if m.s.cohort[m.s.candidate]: break
	assert(not m.Roster.hire(m,"service",0))
	assert(m.s.agents)
	m.advance(240)
	print("ISD ",m.s.investigated," ",m.s.cases)
	assert(m.s.investigated>0)
	print("PASS ISD screens, exposure floor and RAISA")
	quit()
