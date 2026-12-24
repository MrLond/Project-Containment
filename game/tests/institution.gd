extends SceneTree
const Sim=preload("res://scripts/sim.gd")
const Save=preload("res://scripts/save.gd")

func fixture():
	var m=Sim.new()
	m.rng.seed=12
	m.s.cash=100000
	for k in ["lab","block","control","clinic","shop","shelter","barracks"]:
		assert(not m.build(Vector2i(1-m.cells.size(),0),k))
	assert(not m.build(Vector2i(2,0),"safe"))
	assert(not m.acquire("914"))
	for role in ["science","d","doctor","engineer","mtf"]:
		assert(not m.staff(role))
	m.s.auto=false
	assert(not m.ops.Research.request(m,"914"))
	return m

func _initialize():
	var m=fixture()
	var watch=m.s.rooms[Vector2i(-1,0)]
	watch.watch=true
	m.advance(3)
	assert(not m.s.study and "Охрана" in m.s.delay)
	watch.watch=false
	m.advance(21)
	assert(m.s.study and m.s.study.stage==3)
	var t=m.s.study
	for id in t.members:
		assert(m.ops.people[id].pos==t.home)
	assert(Save.write(m.s,"res://../.tools/study.bin"))
	var copy=Sim.new()
	copy.restore(Save.restore("res://../.tools/study.bin"))
	copy.advance(38)
	m.advance(38)
	assert(m.s.points.get("914",0)==14 and m.s.reports.size()==1)
	assert(m.s==copy.s,"Replay mismatch")
	print("PASS escort, guard shortage, progress, report and replay")
	m=fixture()
	m.advance(16)
	assert(m.s.study)
	assert(not m.Response.command(m,"alert"))
	m.advance(0.2)
	assert(not m.s.study and m.s.failed==1)
	for j in m.s.tasks.values():
		assert(j.type!="test")
	assert(not m.Inc.breach(m,"914"))
	m.advance(16)
	assert(m.s.events.is_empty())
	assert(not m.Response.command(m,"alert"))
	m.advance(38)
	assert(not m.s.rooms[Vector2i(2,0)].broken)
	print("PASS abort and recovery")
	m=fixture()
	m.advance(16)
	var subject=m.ops.people[m.s.study.subject]
	m.ops.Services.harm(m,subject,15,"Эксперимент")
	m.advance(40)
	assert(subject.hp==40 and subject.pos==subject.home)
	m.ops.Services.harm(m,subject,100,"Нарушение содержания")
	m.advance(1)
	assert(m.counts.d==0 and m.s.violations==1)
	print("PASS patient and permanent loss")
	var success=false
	for seed_id in 32:
		m=fixture()
		m.rng.seed=seed_id
		m.advance(65)
		if m.s.reports and "травма" in m.s.reports[0]:
			var patient=m.s.people[2]
			assert(patient.role=="d" and patient.hp==40 and patient.pos==patient.home)
			assert(m.s.log.any(func(line):return "Выписан" in line))
			assert(m.s.points["914"]==14)
			print("PASS injury during trial seed ",seed_id)
			success=true
			break
	assert(success)
	if FileAccess.file_exists("res://../build/before/long.bin"):
		var state=Save.restore("res://../build/before/long.bin")
		assert(state!=null)
		m.restore(state)
		m.advance(2.0)
		assert(m.s.has("tasks"))
		print("PASS legacy day ",m.day())
	quit()
