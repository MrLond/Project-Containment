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
	m.rng.seed=8271
	m.s.cash=90000.0
	for x in range(-2,-5,-1):
		assert(not m.build(Vector2i(x,0),["lift","control","lab"][-2-x]))
	for x in range(-2,4):
		assert(not m.build(Vector2i(x,1),["lift","lab","block","gate","safe","safe"][x+2]))
	for x in range(2,5):
		assert(not m.build(Vector2i(x,0),["euclid","euclid","gate"][x-2]))
	for id in ["018","012","914","500"]:
		assert(not m.acquire(id))
	for role in ["science","science","d","guard"]:
		assert(not m.staff(role))
	m.s.people[0].goal=Vector2i(3,0)
	m.s.people.back().goal=Vector2i(0,1)
	v.zoom=3.35
	v.focus_at(Vector2i.ZERO,true)
	game.message("")
	game.until=0
	game.refresh()
	var file=FileAccess.open("res://../.tools/motion.rgb",FileAccess.WRITE)
	for i in 900:
		match i:
			210: assert(not m.Inc.breach(m,"018"))
			240: v.scale_at(v.size*0.5,0.66)
			300,372: assert(not m.Response.command(m,"lock",m.s.rooms[Vector2i(2,0)].zone))
			330: game.set_speed(0)
			360: game.set_speed(1)
			420:
				assert(not m.Raid.launch(m))
				v.focus_approach()
			480: game.set_speed(2)
			630: game.set_speed(3)
			730: v.focus_at(Vector2i.ZERO)
			780: game.set_speed(1)
		if i==299:
			assert(is_equal_approx(v.zoom,3.35*0.66))
		game.frozen=false
		game._process(1.0/60)
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		file.store_buffer(image.get_data())
		await process_frame
	file.close()
	print("PASS capture ",root.size," ",m.s.time)
	quit()
