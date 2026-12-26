extends SceneTree
const Save=preload("res://scripts/save.gd")
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.start_preview()
	m.unlimited=true
	m.rng.seed=401
	for k in ["research","vault","control"]:
		assert(not m.install(Vector2i(m.cells.size()-11,0),k))
	assert(not m.install(Vector2i(3,1),"lab"))
	m.account()
	m.Infra.power(m)
	for j in 2:
		for i in m.HR.pool(m):
			if m.Roster.profile(m,"science",m.s.candidate+i).clearance==4:
				assert(not m.Roster.hire(m,"science",i))
				break
	m.s.auto=false
	assert(not m.acquire("500"))
	assert(not m.ops.Research.request(m,"500"))
	var landing=null
	var lost=0
	for i in 1200:
		m.tick()
		var t=m.s.study
		if t.get("carrying",false) and t.porter in m.ops.people:
			var a=m.ops.people[t.porter]
			if a.has("ride") and a.progress>0.1:
				landing=a.next
				lost=a.id
				m.ops.Services.harm(m,a,1000,"Травма")
				assert(not m.Response.command(m,"alert"))
				m.ops.Services.damage(m,Vector2i(1,1),2)
				m.Infra.power(m)
				break
	assert(landing!=null)
	var path="res://../.tools/alpha-ride.bin"
	assert(Save.write(m.s,path))
	m.restore(Save.restore(path))
	m.advance(4)
	assert(m.s.study.get("parcel")==landing and not m.s.study.porter)
	assert(m.s.bodies[lost].pos==landing)
	assert(not m.Response.command(m,"alert"))
	m.advance(130)
	assert(not m.s.study and m.s.failed==1 and not m.s.science)
	print("PASS alpha lift, courier lost in flight, recovery after blackout")
	quit()
