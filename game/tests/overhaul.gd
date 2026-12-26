extends SceneTree
const Sim=preload("res://scripts/sim.gd")
const Save=preload("res://scripts/save.gd")
const SLOT="res://../.tools/v2-test.bin"
func _initialize():
	var m=Sim.new()
	assert(m.Site.TITLES.size()==36 and m.Site.DEPT.size()==10)
	for kind in m.Site.TITLES:
		assert(kind in m.C.ROOMS)
	m.start_overhaul()
	m.unlimited=true
	for point in [Vector2i(4,0),Vector2i(4,1),Vector2i(4,2)]:
		assert(not m.install(point,"stairs"))
	assert(not m.install(Vector2i(5,2),"gate"))
	var p=Vector2i(6,2)
	assert(not m.build(p,"safe",6,2))
	assert(m.build(Vector2i(6,1),"shop"))
	m.advance(12)
	assert(Save.write(m.s,SLOT))
	m.restore(Save.restore(SLOT))
	m.unlimited=true
	m.advance(68)
	assert(p in m.s.rooms)
	assert(m.upper.size()==6 and p+Vector2i.UP not in m.links)
	assert(m.check(p+Vector2i.UP,"lift"))
	assert(Save.write(m.s,SLOT))
	m.restore(Save.restore(SLOT))
	assert(m.upper.size()==6)
	var before=m.s.duplicate(true)
	assert(m.demolish(p+Vector2i.RIGHT))
	assert(m.s==before)
	assert(not m.demolish(p+Vector2i.RIGHT*5))
	assert(m.upper.size()==5)
	m.start_overhaul()
	m.unlimited=true
	assert(not m.install(Vector2i(4,0),"lab"))
	assert(not m.install(Vector2i(5,0),"keter"))
	var z=m.s.rooms[Vector2i(5,0)].zone
	assert(z==m.s.rooms[Vector2i(4,0)].zone and z!=0)
	assert(m.step(Vector2i.ZERO,Vector2i(5,0))!=m.NONE)
	assert(not m.Response.command(m,"lock",z))
	assert(m.step(Vector2i.ZERO,Vector2i(5,0))==m.NONE)
	assert(not m.Response.command(m,"lock",z))
	assert(not m.Access.permission(m,{"role":"d","clearance":0},Vector2i(4,0),"shift"))
	assert(m.step(Vector2i.ZERO,Vector2i(5,0))!=m.NONE)
	m.start_overhaul()
	var top=Vector2i(4,0)
	var dest=Vector2i(4,1)
	assert(not m.install(top,"lift"))
	assert(not m.install(dest,"lift"))
	var unit=m.s.people[0]
	unit.pos=top
	unit.next=top
	unit.goal=dest
	var car=m.s.lifts[top]
	var power_cut=false
	for i in 70:
		if not unit.has("ride") and unit.pos!=dest: m.Work.travel(m,unit,1)
		m.lifts.tick(m)
		if car.phase=="run" and not power_cut:
			power_cut=true
			m.s.rooms[top].powered=false
			m.routes.clear()
		m.Access.tick(m)
	assert(power_cut and unit.pos==dest and not car.riders and not car.queue and car.phase=="idle")
	assert(m.step(top,dest)==m.NONE)
	m.start_overhaul()
	var plan=Vector2i(-8,0)
	var cash=m.s.cash
	assert(not m.Planning.draft(m,plan,"lab",2,1))
	assert(m.s.cash==cash and plan not in m.links)
	assert(m.build(plan,"lab"))
	m.Planning.discard(m,plan)
	assert(plan not in m.s.plans and m.s.cash==cash and not m.check(plan,"lab"))
	assert(not m.Planning.draft(m,plan,"lab",2,1))
	assert(not m.Planning.draft(m,top,"lab",1,1,plan))
	assert(plan not in m.s.plans)
	assert(not m.Planning.activate(m,[top]))
	m.advance(24)
	assert(top in m.s.rooms)
	assert(not m.Planning.change(m,top,"extend"))
	m.advance(22)
	assert(m.s.rooms[top].width==2)
	assert(not m.Planning.change(m,top,"strength"))
	m.advance(20)
	assert(m.s.rooms[top].strength==2)
	assert(not m.upgrade(top))
	m.advance(25)
	assert(m.s.rooms[top].level==2 and m.s.rooms[top].strength==2)
	print("PASS drafts, expansion, reinforcement and technology")
	print("PASS emergency lift landing")
	print("PASS sectors, lock, clearance")
	print("PASS grid, construction, restore, refusal and demolition")
	quit()
