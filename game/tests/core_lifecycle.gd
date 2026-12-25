extends SceneTree
const Sim=preload("res://scripts/sim.gd")
const Save=preload("res://scripts/save.gd")
const PATH="res://../.tools/core-run.bin"

func _initialize():
	var m=Sim.new()
	m.start_site()
	m.rng.seed=456
	m.s.speed=0
	var p=Vector2i(-8,0)
	assert(not m.build(p,"testlab"))
	m.advance(10)
	assert(m.s.time==0 and p not in m.s.rooms)
	m.s.speed=2
	m.advance(4)
	assert(m.s.study and m.s.projects and m.s.projects[p].work>0)
	assert(Save.write(m.s,PATH))
	var copy=Sim.new()
	copy.restore(Save.restore(PATH))
	copy.enable_core()
	assert(copy.s.projects==m.s.projects and copy.s.study==m.s.study)
	copy.advance(60)
	assert(copy.s.knowledge.get("500")==2 and copy.s.science==12)
	assert(copy.s.people.back().expertise["500"]==2)
	copy.advance(50)
	assert(copy.s.science==12 and copy.s.orders["018"].late)
	assert(copy.s.trust<70)
	print("PASS paused planning, in-flight save, finite research, overdue order")
	m.start_site()
	m.s.auto=false
	for x in [-2,-5,-6]:
		m.ops.Services.damage(m,Vector2i(x,0),2)
	m.advance(1)
	assert(m.s.recovery>0 and m.s.cash>55000 and not m.s.end)
	m.advance(50)
	assert(m.s.recovery==0 and m.s.trust>70)
	assert(not m.Response.command(m,"alert"))
	m.advance(3)
	assert(m.s.alert and not m.s.study)
	assert(not m.Response.command(m,"alert"))
	m.s.trust=0
	m.advance(1)
	assert(m.s.end and m.s.speed==0)
	m.start_site()
	m.s.cash=-50
	m.unlimited=true
	assert(not m.build(p,"stairs"))
	m.advance(17)
	assert(p in m.s.rooms)
	assert(not m.build(p+Vector2i.DOWN,"stairs"))
	m.advance(16)
	assert(m.step(p,p+Vector2i.DOWN)==p+Vector2i.DOWN)
	assert(not m.s.end)
	print("PASS emergency support, recovery, removal, restart, unlimited budget and stairs")
	var start=Time.get_ticks_usec()
	m.start_site()
	m.rng.seed=77
	for day in 20:
		m.advance(60)
		assert(not m.s.end and m.s.people.size()==3)
		for a in m.s.people:
			assert(a.pos in m.links and a.next in m.links)
	assert(m.s.knowledge["500"]==1 and not m.s.study and not m.s.events)
	print("PASS 20 days ",(Time.get_ticks_usec()-start)/12000.0," us/tick")
	quit()
