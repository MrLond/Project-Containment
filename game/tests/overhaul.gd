extends SceneTree
const Sim=preload("res://scripts/sim.gd")
const Save=preload("res://scripts/save.gd")
const SLOT="res://../.tools/v2-test.bin"
func _initialize():
	var m=Sim.new()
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
	print("PASS grid, construction, restore, refusal and demolition")
	quit()
