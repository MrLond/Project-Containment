extends SceneTree
func _initialize():
	for id in ["500","012"]:
		var m=preload("res://scripts/sim.gd").new()
		m.start_foundation(27,"Standard",[],[id])
		var carried=false
		var approved=false
		for i in 1450:
			m.tick()
			var s=m.s
			if id in s.requests and s.requests[id].state=="Решение директора":
				assert(not approved)
				assert(not m.Permits.decide(m,id,"Выдано"))
				approved=true
			if s.study.get("carrying",false):
				assert(m.ops.people[s.study.porter].role=="keeper")
				carried=true
			if s.facts: break
		print(id," ",m.s.delay," ",m.s.study," ",m.s.requests," ",m.s.facts)
		assert(m.s.facts.size()==1 and carried==(id=="500"))
		assert(not m.s.science)
		assert(not m.Discovery.queue(m,"tools"))
		m.advance(70)
		assert("tools" in m.s.projects_done)
	print("PASS A04 / A05 director exception, remote and portable studies, tools")
	quit()
