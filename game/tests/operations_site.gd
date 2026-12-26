extends SceneTree
const Sim=preload("res://scripts/sim.gd")
const Save=preload("res://scripts/save.gd")
const SLOT="res://../.tools/crisis2.bin"
func _initialize():
	var m=Sim.new()
	m.start_foundation()
	m.rng.seed=1444
	m.unlimited=true
	m.s.auto=false
	for row in [[6,0,"research"],[7,0,"lab"],[8,0,"gate"],[9,0,"block"],[10,0,"canteen"],[11,0,"gate"],[12,0,"control"],[3,1,"generator"],[4,1,"generator"],[5,1,"dorm"],[6,1,"hall"],[7,1,"hall"],[8,1,"hall"],[9,1,"hall"],[10,1,"hall"],[11,1,"hall"],[12,1,"hall"],[13,1,"gate"]]:
		assert(not m.install(Vector2i(row[0],row[1]),row[2]))
	m.account()
	m.Infra.power(m)
	for k in ["science","guard","guard","d"]:
		assert(not m.Roster.hire(m,k,0))
	var p=Vector2i(14,1)
	assert(not m.build(p,"safe",3,2))
	m.advance(55)
	assert(p in m.s.rooms)
	assert(not m.Planning.change(m,p,"strength"))
	m.advance(25)
	assert(not m.acquire("914"))
	assert(not m.ops.Research.request(m,"914"))
	var convoy=false
	for i in 2150:
		m.tick()
		if m.s.study and m.s.study.stage==1:
			convoy=true
		if m.s.reports: break
	print("914 ",m.s.delay," ",m.s.reports," ",m.s.study," ",m.s.time)
	assert(convoy and m.s.get("completed",0)>0)
	assert(m.Relations.signal_event(m,"SH"))
	assert(not m.Inc.breach(m,"914","Проверка"))
	m.advance(0.1)
	assert(Save.write(m.s,SLOT))
	var emergency=m.s.events.duplicate(true)
	m.restore(Save.restore(SLOT))
	assert(emergency and m.s.events==emergency)
	assert(not m.Response.command(m,"alert"))
	m.advance(10)
	assert(m.s.alert)
	assert(not m.Response.command(m,"alert"))
	print("PASS SCP-914 design, D convoy, incident restore, alert")
	quit()
