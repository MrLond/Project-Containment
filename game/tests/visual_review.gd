extends SceneTree
var game
var out
func _initialize():
	call_deferred("run")

func capture(title):
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	print(title," ",img.get_size())
	img.save_png(out+title+".png")
	img.resize(720,roundi(img.get_height()*720.0/img.get_width()),Image.INTERPOLATE_LANCZOS)
	img.save_png(out+"mini-"+title+".png")

func run():
	assert(DisplayServer.get_name()!="headless")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	out=ProjectSettings.globalize_path("res://../build/VisualQA/"+OS.get_cmdline_user_args()[0]+"/")
	DirAccess.make_dir_recursive_absolute(out)
	game=preload("res://scenes/game.tscn").instantiate()
	game.testing=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var m=game.sim
	var v=game.view
	game.start(true)
	m.rng.seed=1234
	m.advance(14.05)
	v.motion.sample(m)
	for size in [Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(1080,486)]:
		root.size=size
		await process_frame
		await process_frame
		game.layout()
		game.frame_site()
		v.clamp_camera()
		game.refresh()
		await capture("site"+str(size.x))
		v.zoom=5.7
		v.focus_at(Vector2i(-2,0),true)
		await capture("lab"+str(size.x))
		game.inspect_person(m.s.people.back().id)
		await capture("person"+str(size.x))
		game.close()
	root.size=Vector2i(1280,720)
	await process_frame
	game.layout()
	for pair in [[0,0],[50,100],[100,250],[200,500],[100,250]]:
		if pair[0]:
			var fixture=preload("res://tests/load_world.gd").world(pair[0],pair[1])
			for p in fixture.cells:
				if fixture.s.rooms[p].kind=="post" and p.x%4==0:
					fixture.s.rooms[p].kind="generator"
			fixture.rebuild()
			fixture.enable_core()
			fixture.advance(4)
			m.restore(fixture.s)
			v.zoom=0.56
			v.focus_at(Vector2i(-2,4),true)
		else:
			game.start(true)
			m.rng.seed=1234
			v.clamp_camera()
		if pair==[100,250] and extra:
			for id in ["871","018","012"]:
				m.Inc.breach(m,id)
			m.Raid.launch(m)
		print("CASE ",pair," incidents ",m.s.events.size())
		for i in 25:
			v.queue_redraw()
			await process_frame
		var calls=0
		var tick=0
		var start=Time.get_ticks_usec()
		var last=start
		var times=[]
		var initial=m.s.time
		while last-start<2000000:
			var begin=Time.get_ticks_usec()
			m.advance(0.0 if not times else minf(0.5,times.back()*0.000001))
			tick+=Time.get_ticks_usec()-begin
			v.motion.sample(m)
			v.queue_redraw()
			await process_frame
			var stamp=Time.get_ticks_usec()
			calls+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			times.append(stamp-last)
			last=stamp
		times.sort()
		print("RESULT fps %.1f ms %.2f p95 %.2f tick_ms %.3f calls %.1f mem %.1f"%[times.size()*1000000.0/(last-start),(last-start)/1000.0/times.size(),times[int(times.size()*0.95)]/1000.0,tick*0.0001/maxf(0.1,m.s.time-initial),float(calls)/times.size(),OS.get_static_memory_usage()/1048576.0])
		var frozen=Time.get_ticks_usec()
		var frames=0
		while Time.get_ticks_usec()-frozen<1000000:
			v.queue_redraw()
			await process_frame
			frames+=1
		var draw_ms=(Time.get_ticks_usec()-frozen)*0.001/frames
		var rss=[]
		if OS.get_name()=="Windows":
			OS.execute("powershell.exe",["-NoProfile","-Command","(Get-Process -Id %d).WorkingSet64"%OS.get_process_id()],rss)
		print("REDRAW %.3f ms RSS %.1f MiB"%[draw_ms,float(str(rss[0]).strip_edges())/1048576.0 if rss else 0])
		if pair==[200,500]:
			extra=true
	print("DONE")
	quit()
var extra=false
