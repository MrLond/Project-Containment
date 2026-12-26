extends SceneTree
var game

func _initialize():
	call_deferred("run")

func snap(file):
	for i in 4: await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../build/Overhaul-"+file+".png")

func run():
	game=preload("res://scenes/game.tscn").instantiate()
	game.testing=true
	game.sim.start_foundation()
	root.add_child(game)
	await process_frame
	game.start(true)
	var m=game.sim
	assert(m.s.v2)
	game.message("")
	m.advance(4)
	await snap("Start")
	for k in m.Perimeter.UPGRADES: assert(not m.Perimeter.buy(m,k))
	game.view.center=Vector2(0,-36)
	game.view.clamp_camera()
	game.open_menu("surface")
	await snap("Surface")
	game.open_menu("staff")
	await snap("Personnel")
	game.open_menu("finance")
	await snap("Finance")
	game.open_menu("duty")
	game.inspect_person(m.s.people[0].id)
	await snap("Card")
	game.card("500")
	await process_frame
	game.hiring="science"
	for page in ["hire","orders","market","research","control","journal","options","build"]:
		game.open_menu(page)
		await process_frame
	for group in m.Site.GROUPS:
		game.show_section(group)
		await process_frame
	game.chosen=Vector2i(-4,1)
	game.open_design("914")
	for i in 35: await process_frame
	await snap("Design")
	game.close()
	game.view.center=Vector2(-32,24)
	game.view.clamp_camera()
	game.toggle_section()
	await snap("Live")
	var victim=m.s.people.front()
	m.ops.Services.harm(m,victim,500,"Травма")
	m.advance(2)
	await process_frame
	await process_frame
	assert(victim.id in game.view.cutaway.casualties.remains and victim.id not in game.view.cutaway.actors)
	game.open_menu("build")
	assert(not game.view.cutaway)
	print("PASS overhaul UI and scene switch")
	quit()
