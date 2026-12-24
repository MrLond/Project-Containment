extends SceneTree
const Sim=preload("res://scripts/sim.gd")
const Save=preload("res://scripts/save.gd")
const SLOT="res://../.tools/alarms.bin"

func _initialize():
	var m=Sim.new()
	assert(m.Response.command(m,"alert")!="")
	assert(not m.build(Vector2i(-2,0),"control"))
	assert(not m.build(Vector2i(2,0),"safe"))
	assert(not m.acquire("914"))
	assert(m.Response.command(m,"raid")!="")
	assert(m.Response.command(m,"breach")!="")
	assert(not m.Raid.launch(m))
	assert(not m.Inc.breach(m,"914"))
	assert(not m.Response.command(m,"raid"))
	m.advance(0.1)
	var g=m.s.people[0]
	assert(g.goal==Vector2i.ZERO)
	var raider=m.s.raiders[0]
	raider.approach=0
	assert(not m.Response.command(m,"breach"))
	m.advance(0.1)
	assert(g.goal==Vector2i(2,0))
	assert(Save.write(m.s,SLOT))
	m.restore(Save.restore(SLOT))
	assert(m.s.alarm_mode=="breach" and m.s.alert)
	m.s.events["914"].amount=0
	m.advance(0.1)
	assert(m.s.alarm_mode=="raid" and m.s.alert)
	assert(m.s.people[0].goal==Vector2i.ZERO)
	var carrier=m.s.raiders[1]
	carrier.approach=0
	carrier.loot="914"
	carrier.pos=Vector2i(2,0)
	carrier.next=carrier.pos
	m.Response.respond(m,m.s.people[0])
	assert(m.s.people[0].goal==carrier.pos)
	for a in m.s.raiders:
		a.hp=0
	m.advance(0.1)
	assert(not m.s.alert and m.s.alarm_mode=="")
	assert(not m.Response.command(m,"alert"))
	m.advance(1)
	assert(m.s.alert and m.s.alarm_mode=="alert")
	var legacy=m.s.duplicate(true)
	legacy.erase("alarm_mode")
	legacy.local={"lab":true}
	legacy.rooms[Vector2i.ZERO].watch=true
	legacy.tasks[g.id]={"type":"post"}
	assert(Save.write(legacy,SLOT))
	var file=FileAccess.open(SLOT,FileAccess.READ_WRITE)
	file.store_32(3)
	file.close()
	m.restore(Save.restore(SLOT))
	assert(m.s.alarm_mode=="alert" and not m.s.has("local"))
	assert(not m.s.rooms[Vector2i.ZERO].has("watch") and not m.s.tasks.has(g.id))
	assert(not m.Response.command(m,"alert"))
	m.advance(1)
	assert(not m.s.alert)
	print("PASS alarm priorities, interception, automatic stand-down, save and v3 migration")
	quit()
