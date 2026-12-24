extends SceneTree

var game
func _initialize():
	call_deferred("run")

func capture(title):
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var img = root.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://../build/"+title+".png"))

func run():
	game = preload("res://scenes/game.tscn").instantiate()
	game.testing = true
	root.add_child(game)
	game.page = ""
	game.close()
	game.sim.s.speed = 0
	await capture("initial")
	var m = game.sim
	m.s.cash = 80000.0
	for x in [2,3]:
		m.build(Vector2i(x,0),"safe")
	m.acquire("914")
	m.acquire("500")
	for x in range(4,7):
		m.build(Vector2i(x,0),["gate","euclid","euclid"][x-4])
	m.acquire("018")
	m.acquire("012")
	m.build(Vector2i(-2,0),"lift")
	m.build(Vector2i(-2,1),"lift")
	for x in range(-1,6):
		m.build(Vector2i(x,1),["lab","block","control","barracks","gate","keter","keter"][x+1])
	m.acquire("871")
	for role in ["science","d","guard","guard","mtf"]:
		m.staff(role)
	m.s.speed = 1
	m.advance(8)
	m.s.speed = 0
	game.view.zoom = 1.24
	game.view.focus_at(Vector2i(2,0),true)
	game.toast.text = ""
	game.toast.visible = false
	game.refresh()
	await capture("overview")
	for page in ["staff","finance","build","control","scp","room","card","system","place"]:
		game.chosen = Vector2i(3,0)
		game.subject = "500"
		game.mode = "hall"
		game.open_menu(page)
		await capture(page)
		assert(game.panel.get_rect().end.x <= game.size.x+1)
		assert(game.panel.get_rect().end.y <= game.size.y-50)
	game.show_section("euclid")
	await capture("euclid")
	game.close()
	m.Inc.breach(m,"018")
	m.Raid.launch(m)
	m.s.speed = 1
	m.advance(1.7)
	m.s.speed = 0
	game.view.queue_redraw()
	game.refresh()
	await capture("incident")
	game.go_to_event()
	assert(game.view.center.x<0)
	game.view.clamp_camera()
	await capture("approach")
	print("PASS screen ",game.size)
	game.queue_free()
	quit()
