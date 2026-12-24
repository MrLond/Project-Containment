extends SceneTree
const Sim=preload("res://scripts/sim.gd")
const Save=preload("res://scripts/save.gd")
const Motion=preload("res://scripts/motion.gd")
const TOP=Vector2i(-2,0)
const LOW=Vector2i(-2,2)
const SLOT="res://../.tools/transport.bin"

func fixture():
	var m=Sim.new()
	m.rng.seed=12
	m.s.cash=90000
	for y in 3:
		assert(not m.build(Vector2i(-2,y),"lift"))
	m.s.auto=false
	return m

func calls():
	var m=fixture()
	var c=m.s.lifts[TOP]
	var a=m.s.people[0]
	a.pos=LOW
	a.next=LOW
	a.goal=TOP
	var b=m.agent("guard",TOP)
	b.goal=LOW
	m.s.people.append(b)
	var unloaded=-1
	var boarded=-1
	for i in 170:
		for person in [a,b]:
			if not person.has("ride") and person.goal!=person.pos:
				m.Work.travel(m,person,1)
		m.lifts.tick(m)
		if i==9:
			assert(c.y>0 and c.y<2 and c.riders.is_empty())
			assert(a.has("waiting") and b.has("waiting") and a.pos==LOW and b.pos==TOP)
		if a.has("ride"):
			assert(b.has("waiting") and a.pos==LOW)
			assert(not m.demolish(LOW).is_empty())
		if a.pos==TOP and unloaded<0:
			unloaded=i
			assert(c.phase=="exit" and c.door==1 and not b.has("ride"))
		if b.has("ride") and boarded<0:
			boarded=i
			assert(unloaded>0 and c.phase=="board" and c.door==1)
	assert(boarded-unloaded>=10 and b.pos==LOW and c.y==2 and c.phase=="idle")
	assert(c.queue.is_empty() and c.riders.is_empty())
	print("PASS empty pickup, exit before entry ticks ",boarded-unloaded,", parked at ",c.y)

func round_trip(speed):
	var m=fixture()
	assert(not m.build(Vector2i(-3,0),"lab"))
	assert(not m.build(Vector2i(-1,2),"block"))
	assert(not m.build(Vector2i(2,0),"safe"))
	assert(not m.acquire("914"))
	assert(not m.staff("science"))
	assert(not m.staff("d"))
	assert(not m.ops.Research.request(m,"914"))
	m.s.speed=speed
	var motion=Motion.new()
	motion.reset(m)
	var trips={}
	var saved=false
	var copy
	var together=false
	for i in 900:
		m.advance(0.1/speed)
		motion.snapshot(m)
		if copy:
			copy.advance(0.1/speed)
			assert(m.s.lifts==copy.s.lifts)
		if m.s.reports:
			break
		var t=m.s.study
		assert(t)
		var first=m.ops.people[t.members[0]]
		if t.stage in [1,5] and not t.wounded:
			for uid in t.members:
				var a=m.ops.people[uid]
				assert(a.pos==first.pos and a.next==first.next and a.progress==first.progress)
			if t.stage==1 and first.pos==Vector2i(-1,2):
				together=true
			var c=m.s.lifts[TOP]
			if c.phase=="run" and c.y>0 and c.y<2:
				trips[t.stage]=true
				assert(c.riders.size()==3)
				for uid in t.members:
					assert(absf(motion.poses[uid].end.y-26-c.y*77)<0.001)
				if not saved:
					saved=true
					m.s.speed=0
					var frozen=m.s.duplicate(true)
					m.advance(2)
					assert(m.s==frozen)
					m.s.speed=speed
					assert(Save.write(m.s,SLOT))
					copy=Sim.new()
					copy.restore(Save.restore(SLOT))
					assert(copy.s.lifts==m.s.lifts)
	assert(together and saved and 1 in trips and 5 in trips and m.s.points.get("914")==14)
	assert(copy.s.reports==m.s.reports)
	for a in m.s.people:
		assert(a.pos==a.home)
	print("PASS round trip x",speed," including save and pause at ",m.s.time)

func migration():
	var m=fixture()
	var a=m.s.people[0]
	a.pos=TOP
	a.next=TOP+Vector2i.DOWN
	a.goal=LOW
	a.progress=0.5
	m.s.erase("lifts")
	assert(Save.write(m.s,SLOT))
	var f=FileAccess.open(SLOT,FileAccess.READ_WRITE)
	f.store_32(2)
	f.close()
	m.restore(Save.restore(SLOT))
	a=m.s.people[0]
	assert(a.next==TOP and a.progress==0)
	m.advance(4)
	assert(a.has("ride") or a.pos==LOW)
	print("PASS legacy lift migration")

func cancel_and_capacity():
	var m=fixture()
	m.s.people.clear()
	var c=m.s.lifts[TOP]
	for i in 8:
		var a=m.agent("guard",TOP)
		a.goal=LOW
		m.s.people.append(a)
	for i in 160:
		if i==1:
			m.s.people.back().goal=TOP
		for a in m.s.people:
			if not a.has("ride") and a.pos!=a.goal:
				m.Work.travel(m,a,1)
		m.lifts.tick(m)
		assert(c.riders.size()<=6)
		if i==8:
			assert(c.riders.size()==6 and c.queue.size()==1)
			assert(not m.s.people.back().has("waiting"))
	for a in m.s.people:
		assert(a.pos==a.goal)
	assert(c.phase=="idle")
	print("PASS cancelled call and two batches")

func _initialize():
	cancel_and_capacity()
	calls()
	for speed in [1,2,3]:
		round_trip(speed)
	migration()
	quit()
