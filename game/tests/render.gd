extends SceneTree

const LoadWorld = preload("res://tests/load_world.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(DisplayServer.get_name()!="headless")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var game=preload("res://scenes/game.tscn").instantiate()
	game.testing=true
	root.add_child(game)
	# Keep drawing even when another window takes focus.
	process_frame.connect(func(): game.frozen=false)
	print("Render ",root.size," vsync=",DisplayServer.window_get_vsync_mode())
	for pair in [[50,100],[100,250],[200,500]]:
		var fixture=LoadWorld.world(pair[0],pair[1])
		fixture.advance(4.0)
		game.sim.restore(fixture.s)
		game.view.zoom=0.56
		game.view.focus_at(Vector2i(-2,4),true)
		for i in 30:
			await process_frame
		var intervals=[]
		var initial=game.sim.s.time
		var start=Time.get_ticks_usec()
		var last=start
		while last-start<3000000:
			await process_frame
			var stamp=Time.get_ticks_usec()
			intervals.append(stamp-last)
			last=stamp
		intervals.sort()
		print(pair," avg FPS %.1f p95 %.2f ms game seconds %.1f"%[intervals.size()*1000000.0/(last-start),intervals[ceili(intervals.size()*0.95)-1]/1000.0,game.sim.s.time-initial])
		assert(game.sim.s.time-initial>=2.8)
	print("PASS render")
	quit()
