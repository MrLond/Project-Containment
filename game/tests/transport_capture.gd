extends SceneTree
# Fixed frame interval, real game scene and renderer. No audio or user slot.
func _initialize():
	call_deferred("record")

func record():
	assert(DisplayServer.get_name()!="headless")
	var game=preload("res://scenes/game.tscn").instantiate()
	game.testing=true
	root.add_child(game)
	game.set_process(false)
	root.gui_disable_input=true
	await process_frame
	var m=game.sim
	var v=game.view
	m.rng.seed=12
	m.s.cash=90000.0
	for y in 3:
		assert(not m.build(Vector2i(-2,y),"lift"))
	assert(not m.build(Vector2i(-3,0),"lab"))
	assert(not m.build(Vector2i(-1,2),"block"))
	assert(not m.build(Vector2i(2,0),"safe"))
	assert(not m.acquire("914"))
	assert(not m.staff("science"))
	assert(not m.staff("d"))
	m.s.auto=false
	assert(not m.ops.Research.request(m,"914"))
	v.zoom=2.8
	v.focus_at(Vector2i(-2,1),true)
	game.message("")
	game.until=0
	game.refresh()
	var file=FileAccess.open("res://../.tools/transport.rgb",FileAccess.WRITE)
	for i in 2190:
		if i==580:
			v.zoom=2.25
			v.focus_at(Vector2i(0,1))
		if i==1480:
			v.zoom=2.8
			v.focus_at(Vector2i(-2,1))
		game.frozen=false
		game._process(1.0/30)
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		file.store_buffer(image.get_data())
		await process_frame
	file.close()
	print("PASS capture ",root.size," ",m.s.time," ",m.s.reports)
	quit()
