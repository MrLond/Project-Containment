extends SceneTree

const Sim = preload("res://scripts/sim.gd")
const Save = preload("res://scripts/save.gd")
const DEST = "res://../.tools/long.bin"

func _initialize():
	var m = Sim.new()
	m.s.cash = 180000
	m.rng.seed = 1234567
	for k in ["safe","safe","gate","euclid","euclid","gate","keter"]:
		assert(not m.build(Vector2i(m.cells.size()-1,0),k))
	for p in m.chambers:
		assert(not m.upgrade(p))
	for k in ["control","lab","block","barracks"]:
		assert(not m.build(Vector2i(-m.cells.size()+8,0),k))
	for id in m.C.OBJECTS:
		assert(not m.acquire(id))
	for role in ["science","d","guard","mtf"]:
		assert(not m.staff(role))
	assert(not m.Response.train(m,1))
	var a = m.s.people[0]
	a.hp = 0
	m.advance(9)
	assert(m.s.stats.deaths==1 and a.hp>0)
	assert(m.s.rooms[m.locate("500")].zone==m.s.rooms[m.locate("914")].zone)
	assert(not m.Inc.breach(m,"018"))
	assert(not m.Inc.breach(m,"871"))
	assert(not m.Raid.launch(m))
	assert(not m.Response.command(m,"call"))
	m.advance(0.5)
	assert(Save.write(m.s,DEST))
	var copy = Sim.new()
	copy.restore(Save.restore(DEST))
	m.advance(60)
	copy.advance(60)
	for k in m.s:
		if m.s[k]!=copy.s[k]:
			print(k,": ",m.s[k]," vs ",copy.s[k])
	assert(m.s==copy.s)
	for i in 12:
		m.advance(60)
		assert(Save.write(m.s,DEST))
		assert(Save.restore(DEST)==m.s)
		assert(m.s.cash>0 and not m.s.end)
		for actor in m.s.people+m.s.raiders:
			assert(actor.pos in m.s.rooms and actor.next in m.s.rooms)
		assert(m.s.log.size()<=m.ops.O.LOG_SIZE)
	print("PASS long day=",m.day()," peak=",roundi(m.s.stats.peak)," stats=",m.s.stats)
	quit()
