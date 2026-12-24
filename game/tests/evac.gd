extends SceneTree
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.s.cash=200000
	var x=-2
	for kind in ["control","shelter","lab","lab","shelter","block","shop","clinic","barracks"]:
		assert(not m.build(Vector2i(x,0),kind))
		x-=1
	for i in 6:
		assert(not m.staff("science"))
	for role in ["d","engineer","doctor","mtf"]:
		assert(not m.staff(role))
	m.s.rooms[Vector2i(-1,0)].watch=true
	assert(not m.Response.command(m,"alert"))
	m.advance(13)
	var targets={}
	for a in m.s.people:
		if a.role in ["science","doctor","engineer"]:
			assert(m.s.rooms[a.pos].kind=="shelter")
			targets[a.pos]=targets.get(a.pos,0)+1
			assert(targets[a.pos]<=5)
	assert(targets.size()==2)
	m.ops.Services.damage(m,Vector2i(-6,0),2)
	m.advance(9)
	for a in m.s.people:
		assert(a.role=="mtf" or a.pos!=Vector2i(-6,0))
	assert(not m.Response.command(m,"alert"))
	m.advance(20)
	assert(not m.s.rooms[Vector2i(-6,0)].broken)
	print("PASS evac")
	quit()
