extends SceneTree
const Sim=preload("res://scripts/sim.gd")
const Save=preload("res://scripts/save.gd")
const SLOT="res://../.tools/parcel.bin"

func _initialize():
	var m=Sim.new()
	m.start_foundation()
	m.unlimited=true
	for k in ["research","lab","vault","testlab"]:
		assert(not m.install(Vector2i(6+["research","lab","vault","testlab"].find(k),0),k))
	m.account()
	m.Infra.power(m)
	var p=Vector2i(8,0)
	assert(not m.acquire("500",p))
	assert(m.acquire("500"))
	for i in m.HR.pool(m):
		if m.Roster.profile(m,"science",m.s.candidate+i).clearance==4:
			assert(not m.Roster.hire(m,"science",i))
			break
	m.s.auto=false
	assert(not m.ops.Research.request(m,"500"))
	var loaded=false
	var at_lab=false
	var returned=false
	for i in 1400:
		m.tick()
		var t=m.s.study
		if t.get("carrying",false):
			if not loaded:
				assert(Save.write(m.s,SLOT))
				m.restore(Save.restore(SLOT))
				loaded=true
			var a=m.ops.people[t.porter]
			if t.stage==3 and a.pos==Vector2i(7,0): at_lab=true
			if at_lab and t.stage==5 and a.pos==p: returned=true
		if m.s.get("completed",0)>0: break
	print("Protocol ",m.s.delay," ",m.s.time)
	assert(loaded and at_lab and returned and m.s.science>0 and m.locate("500")==p)
	print("PASS transfer, study in lab, live restore, return to storage")
	quit()
