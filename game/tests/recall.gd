extends SceneTree
const Save=preload("res://scripts/save.gd")
const SLOT="res://../.tools/recall2.bin"

func _initialize():
	for target in [1,3,5]:
		var m=preload("res://scripts/sim.gd").new()
		m.start_foundation()
		m.unlimited=true
		m.rng.seed=46
		for row in [["research",6],["lab",7],["control",8],["hall",9],["vault",10]]:
			assert(not m.install(Vector2i(row[1],0),row[0]))
		m.account()
		m.Infra.power(m)
		var home=Vector2i(10,0)
		assert(not m.acquire("500",home))
		for j in 2:
			for i in m.HR.pool(m):
				if m.Roster.profile(m,"science",m.s.candidate+i).clearance==4:
					assert(not m.Roster.hire(m,"science",i))
					break
		m.s.auto=false
		assert(not m.ops.Research.request(m,"500"))
		var courier
		for i in 900:
			m.tick()
			var t=m.s.study
			if t.get("stage",-1)!=target: continue
			var a=m.ops.people[t.porter]
			if a.pos.x==9 or target==3:
				courier=a
				break
		assert(courier and m.s.study.carrying)
		assert(not m.Response.command(m,"alert"))
		m.advance(0.5)
		assert(m.s.study.recall and m.s.failed==1 and not m.s.study.members)
		if target==3:
			m.ops.Services.harm(m,courier,1000,"Травма")
			m.advance(2)
			assert(m.s.study.porter==0 and m.s.study.parcel==Vector2i(7,0))
		assert(Save.write(m.s,SLOT))
		m.restore(Save.restore(SLOT))
		assert(m.s.study.carrying and m.Raid.choose(m,Vector2i.ZERO)==m.NONE)
		assert(m.ops.Research.request(m,"500"))
		assert(not m.Response.command(m,"alert"))
		var seen=false
		for i in 600:
			m.tick()
			if not m.s.study: break
			var uid=m.s.study.porter
			if uid and m.ops.people[uid].pos==home:
				if target==3: assert(uid!=courier.id)
				seen=true
		assert(seen and not m.s.study and m.s.science==0 and m.locate("500")==home)
		assert(m.s.failed==1)
	print("PASS interrupted outbound, death in lab, interrupted return, recovery after save")
	quit()
