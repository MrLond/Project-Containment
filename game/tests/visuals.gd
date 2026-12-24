extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game=preload("res://scenes/game.tscn").instantiate()
	game.testing=true
	root.add_child(game)
	await process_frame
	await process_frame
	game.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var m=game.sim
	var v=game.view
	m.s.speed=0
	var state=m.s.duplicate(true)
	var keys=m.C.ROOMS.keys()+m.C.OBJECTS.keys()
	for k in keys:
		var frames=v.art.frames[k]
		assert(frames.size()==4 and v.art.tiles.has(k))
		for t in frames:
			assert(t.region.size==v.UNIT and Rect2(Vector2.ZERO,t.atlas.get_size()).encloses(t.region))
	for wh in [Vector2(960,540),Vector2(1200,540),Vector2(960,720)]:
		game.size=wh
		await process_frame
		assert(game.size==wh)
		for id in m.C.OBJECTS:
			game.card(id)
			await process_frame
			await process_frame
			var rect=game.panel.get_rect()
			assert(rect.end.x<=wh.x and rect.end.y<=wh.y-54)
			assert(game.list.size.x<=game.scroll.size.x+1)
			assert(not v.building and game.tabs.scp.button_pressed)
			assert(v.art.OBJECTS.has(id))
		game.open_menu("build")
		assert(v.building)
		game.close()
		assert(not v.building)
		v.scale_at(wh/2,0.01)
		await process_frame
	assert(m.s==state)
	var p=Vector2i(-1,0)
	assert(not m.build(Vector2i(-2,0),"shop"))
	assert(not m.build(Vector2i(-3,0),"clinic"))
	assert(not m.staff("doctor") and not m.staff("engineer"))
	m.ops.Services.damage(m,p,2)
	var guard=m.s.people[0]
	guard.hp=10
	m.s.speed=1
	m.advance(1)
	assert(m.s.rooms[p].broken)
	m.advance(22)
	assert(not m.s.rooms[p].broken and guard.hp==90)
	print("PASS visuals / atlases, cards, grid, pause, repair")
	quit()
