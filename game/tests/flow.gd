extends SceneTree

var game
func _initialize():
	call_deferred("run")

func tap(pos):
	for pressed in [true,false]:
		var e = InputEventScreenTouch.new()
		e.index = 0
		e.position = root.get_final_transform()*pos
		e.pressed = pressed
		Input.parse_input_event(e)
		await process_frame
		await process_frame

func press(prefix):
	for button in game.hud.find_children("*","Button",true,false):
		if button.text.begins_with(prefix):
			if game.list.is_ancestor_of(button):
				game.scroll.ensure_control_visible(button)
			await process_frame
			await process_frame
			await tap(button.get_global_rect().get_center())
			return
	assert(false,"Missing button "+prefix)

func run():
	game = preload("res://scenes/game.tscn").instantiate()
	game.testing = true
	root.add_child(game)
	await process_frame
	await process_frame
	game.set_speed(0)
	var start = game.sim.s.cash
	await tap(Vector2(82,game.size.y-40))
	await press("Keter")
	await press("Камера Keter")
	assert(game.page=="place" and game.view.valid)
	await press("Построить")
	var p = Vector2i(2,0)
	assert(game.sim.s.rooms.has(p))
	# Tap the displayed tile, including during the automatic pan after building.
	var point=(Vector2(p)*game.view.TILE-game.view.eye)*game.view.lens+game.size/2
	assert(game.get_rect().has_point(point))
	await tap(point)
	await press("SCP-871")
	assert(game.sim.locate("871")==p)
	assert(is_equal_approx(game.sim.s.cash,start-25000.0))
	await tap(Vector2(75,game.size.y-40))
	await press("Администрация")
	await press("Центр управления")
	if not game.view.valid:
		game.view.focus_at(Vector2i(-2,0))
		await tap(game.size/2)
	await press("Построить")
	assert(game.sim.controls==1)
	await tap(Vector2(game.size.x-90,game.size.y-40))
	await press("№")
	assert(game.sim.blocked(p))
	await press("Вызвать")
	assert(game.sim.s.eta>0)
	assert(game.alarm_buttons.breach.disabled and game.alarm_buttons.raid.disabled)
	assert(not game.sim.Inc.breach(game.sim,"871"))
	game.refresh()
	await press("Побег SCP")
	assert(game.sim.s.alarm_mode=="breach")
	await press("Отбой")
	assert(not game.sim.s.alert)
	print("PASS touch flow / Keter / order / control / lock / mtf")
	quit()
