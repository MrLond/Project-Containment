extends SceneTree
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.start_foundation()
	var origin=Vector2i(2,0)
	var goal=Vector2i(2,1)
	assert(m.step(origin,goal)==goal)
	for i in 20:
		var a=m.agent("guard",origin)
		m.s.people.append(a)
		a.goal=goal
		m.Work.travel(m,a,1.0)
	m.lifts.tick(m)
	m.sample_wait()
	assert(m.step(origin,goal)==Vector2i(1,0))
	var path=origin
	var used_stair=false
	for i in 20:
		var q=m.step(path,goal)
		assert(q!=m.NONE)
		if q.y!=path.y: used_stair=m.s.rooms[q].kind=="stairs"
		path=q
		if path==goal: break
	assert(used_stair and path==goal)
	var walker=m.agent("guard",origin)
	m.s.people.append(walker)
	walker.goal=goal
	var hall=false
	var climbed=false
	for i in 200:
		m.Access.tick(m)
		m.Work.travel(m,walker,1)
		if walker.pos==Vector2i(-1,0):
			hall=true
			assert(walker.get("depth",0.0)==0 and not m.s.rooms[walker.pos].door)
		if walker.pos==Vector2i(-3,1): climbed=true
		if walker.pos==goal: break
	assert(climbed and hall and walker.pos==goal and not walker.has("ride"))
	m.start_foundation()
	m.unlimited=true
	for k in ["barracks","hall","vault"]:
		assert(not m.install(Vector2i(m.cells.size()-11,0),k))
	m.account()
	assert(not m.Roster.hire(m,"rapid",0))
	var trt=m.s.people.back()
	assert(not m.staff("guard",false))
	assert(not m.acquire("500"))
	m.s.auto=false
	m.advance(14)
	assert(not m.Inc.breach(m,"500","Проверка"))
	var reacted=false
	for i in 300:
		m.tick()
		if trt.goal==Vector2i(8,0) and trt.pos.x>=7 and trt.working: reacted=true
		if not m.s.events: break
	assert(reacted and not m.s.events)
	m.start_foundation()
	var g=Vector2i(1,0)
	m.ops.Services.damage(m,Vector2i(1,1),2)
	m.Infra.power(m)
	for i in 310: m.Access.tick(m)
	assert(m.step(Vector2i.ZERO,g)==m.NONE)
	m.s.rooms[Vector2i(1,1)].broken=false
	m.Infra.power(m)
	assert(m.step(Vector2i.ZERO,g)==g)
	print("PASS routing around lift queue and gate battery reset")
	quit()
