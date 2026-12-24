extends SceneTree

var game
func _initialize():
	call_deferred("run")

func finger(index,xy,pressed):
	var e = InputEventScreenTouch.new()
	e.index = index
	e.position = root.get_final_transform()*xy
	e.pressed = pressed
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func tap(xy):
	await finger(0,xy,true)
	await finger(0,xy,false)

func run():
	game = preload("res://scenes/game.tscn").instantiate()
	game.testing = true
	root.add_child(game)
	await process_frame
	await process_frame
	await tap(game.size/2)
	assert(game.page=="room","Touch did not select")
	game.close()
	await tap(Vector2(70,game.size.y-40))
	assert(game.page=="build","Toolbar failed")
	game.close()
	var pos = game.size*0.5
	await finger(0,pos,true)
	await finger(1,pos+Vector2(70,0),true)
	var drag = InputEventScreenDrag.new()
	drag.index = 1
	drag.position = root.get_final_transform()*(pos+Vector2(110,0))
	drag.relative = Vector2(40,0)
	Input.parse_input_event(drag)
	await process_frame
	await finger(1,pos+Vector2(110,0),false)
	await finger(0,pos,false)
	assert(game.view.zoom>3 and game.page=="","Pinch led to selection")
	for wh in [Vector2(960,540),Vector2(1080,540),Vector2(1170,540),Vector2(1200,540),Vector2(960,720)]:
		game.size = wh
		game.open_menu("staff")
		await process_frame
		await process_frame
		for node in game.hud.get_children():
			if node.visible and node is PanelContainer:
				assert(node.position.x>=0 and node.get_rect().end.x<=wh.x and node.get_rect().end.y<=wh.y)
		game.close()
		print("PASS layout ",wh)
	print("PASS synthetic touch")
	quit()
