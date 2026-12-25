extends SceneTree
var game
func _initialize():
	call_deferred("run")

func press(prefix):
	for b in game.list.find_children("*","Button",true,false):
		if b.text.begins_with(prefix):
			b.pressed.emit()
			return
	assert(false,prefix)

func run():
	game=preload("res://scenes/game.tscn").instantiate()
	game.testing=true
	root.add_child(game)
	await process_frame
	game.start(true)
	var m=game.sim
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_SPACE
	game._input(key)
	assert(m.s.speed==0)
	for page in ["orders","staff","finance","journal","research","dev","control","build"]:
		game.open_menu(page)
		await process_frame
		assert(game.page==page)
	game.open_menu("staff")
	press("Нанять")
	assert(game.page=="hire")
	press("Нанять")
	assert(m.s.people.size()==3)
	game.hiring="science"
	game.open_menu("hire")
	press("Нанять")
	assert(m.s.people.size()==4 and m.s.people.back().approach>0)
	game.chosen=Vector2i(-8,0)
	game.prepare("stairs")
	press("Построить")
	assert(m.s.projects.has(game.chosen))
	game.open_menu("control")
	assert(game.alarm_buttons.keys()==["alert"])
	press("Общая тревога")
	assert(m.s.alert)
	press("Отбой")
	assert(not m.s.alert)
	game.card("012")
	await process_frame
	game.close()
	game.frame_site()
	game.set_speed(1)
	m.advance(5)
	game.refresh()
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/Core-PC.png"))==OK)
	print("PASS core UI, candidate, planning, manual alarm")
	quit()
