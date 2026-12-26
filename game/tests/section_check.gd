extends SceneTree

var game
func _initialize():
	call_deferred("run")

func capture(file):
	for i in 5: await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		assert(img.save_png("res://../build/"+file+".png")==OK)

func run():
	var track=preload("res://scripts/section_path.gd")
	assert(track.flight(0)==Vector2.ZERO and track.flight(1).is_equal_approx(Vector2(0,1)))
	var previous=track.flight(0)
	for i in range(1,101):
		var sample=track.flight(i/100.0)
		assert(sample.y>=previous.y and sample.distance_to(previous)<0.28)
		previous=sample
	game=preload("res://scenes/game.tscn").instantiate()
	game.testing=true
	root.add_child(game)
	await process_frame
	var m=game.sim
	preload("res://scripts/section_demo.gd").populate(m)
	assert(m.s.lifts.size()==2)
	var v=game.view
	v.zoom=1.63
	v.center=Vector2(-40,44)
	v.clamp_camera()
	m.advance(1.3)
	game.message("")
	m.s.speed=0
	await capture("Overhaul-2D")
	var before=m.s.duplicate(true)
	game.toggle_section()
	await capture("Overhaul-Section")
	assert(m.s==before)
	v.zoom=5.1
	v.center=Vector2(-207,79)
	v.clamp_camera()
	await capture("Overhaul-Detail")
	for rate in [1,2,3]:
		m.s.speed=rate
		for i in 30:
			m.advance(0.04)
			await process_frame
		assert(v.cutaway.actors.size()==v.motion.poses.size())
	game.toggle_section()
	assert(not v.cutaway)
	print("PASS section comparison")
	quit()
