extends SceneTree
const Sim=preload("res://scripts/sim.gd")

func _initialize():
	var idle=0
	var longest=0
	var transfers=0
	for seed_value in 12:
		var m=Sim.new()
		m.rng.seed=seed_value+80
		var a=m.s.people[0]
		var rest=0
		for i in 600:
			var last=a.pos
			m.tick()
			if last!=a.pos:
				transfers+=1
			if last==a.pos and a.progress==0:
				idle+=1
				rest+=1
				longest=maxi(longest,rest)
			else:
				rest=0
	assert(longest<=17 and transfers>240)
	print("12 starts x 60s / guard idle %.1f%% max %.1fs transfers %.1f"%[idle/72.0,longest*0.1,transfers/12.0])
	for role in ["guard","science","d","mtf"]:
		var m=Sim.new()
		var a=m.agent(role,Vector2i.ZERO)
		a.goal=Vector2i.RIGHT
		var n=0
		while a.pos!=a.goal and n<40:
			m.Work.travel(m,a,m.C.STAFF[role][5])
			n+=1
		print(role," per tile ",n*0.1)
		assert(n==ceili(10.0/m.C.STAFF[role][5]))
	var m=Sim.new()
	m.rng.seed=812
	assert(not m.build(Vector2i(-2,0),"lab"))
	assert(not m.build(Vector2i(2,0),"safe"))
	assert(not m.acquire("914"))
	assert(not m.staff("science"))
	var a=m.s.people.back()
	while not a.working and m.s.time<18:
		m.tick()
	var started=m.s.time
	assert(a.working and is_equal_approx(a.wait,12.0))
	while a.working and m.s.time<35:
		m.tick()
	var duration=m.s.time-started
	assert(duration>=12 and duration<=12.21)
	print("PASS tempo / first research at ",started," duration ",duration)
	quit()
