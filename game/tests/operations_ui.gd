extends SceneTree
var game

func _initialize():
	call_deferred("run")

func capture(name):
	await process_frame
	await process_frame
	assert(game.panel.get_rect().end.x<=game.size.x and game.panel.get_rect().end.y<=game.size.y-50)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/"+name+".png"))==OK)

func run():
	game=preload("res://scenes/game.tscn").instantiate()
	game.testing=true
	root.add_child(game)
	game.set_process(false)
	var m=game.sim
	var v=game.view
	m.s.cash=110000
	m.rng.seed=123
	for k in ["clinic","shop","shelter","lab","block","control"]:
		assert(not m.build(Vector2i(1-m.cells.size(),0),k))
	assert(not m.build(Vector2i(2,0),"safe"))
	assert(not m.acquire("914"))
	for role in ["doctor","engineer","science","d"]:
		assert(not m.staff(role))
	m.advance(22)
	m.ops.Services.damage(m,Vector2i(-3,0),2)
	m.advance(1)
	m.s.speed=0
	v.zoom=2.5
	v.focus_at(Vector2i(-2,0),true)
	game.refresh()
	game.open_menu("research")
	await capture("Studies")
	game.chosen=Vector2i(-2,0)
	game.open_menu("room")
	await capture("Clinic")
	game.open_menu("journal")
	await capture("Journal")
	game.close()
	var a=m.s.people[1]
	var point=(v.motion.poses[a.id].at(v.motion.alpha)-Vector2(0,12))/v.PX
	var screen=(point-v.eye)*v.lens+v.size*0.5
	v.finger(0,screen,true)
	v.finger(0,screen,false)
	assert(game.page=="person" and game.person_id==a.id)
	await capture("Doctor")
	for key in ["control","dept"]:
		game.open_menu(key)
		await capture(key)
	print("PASS operations UI")
	quit()
