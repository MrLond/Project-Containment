extends SceneTree
const Load=preload("res://tests/load_world.gd")
const Game=preload("res://scenes/game.tscn")
func _initialize():
	call_deferred("run")

func run():
	var game=Game.instantiate()
	game.testing=true
	game.sim.start_preview()
	root.add_child(game)
	await process_frame
	var m=game.sim
	game.frame_site()
	for pair in [[17,4],[25,25],[50,100],[100,250],[200,500]]:
		if pair[1]!=4:
			var load_site=Load.world(pair[0],pair[1])
			load_site.s.people[0].role="engineer"
			load_site.account()
			load_site.enable_core()
			load_site.s.v2=true
			for p in load_site.cells:
				var r=load_site.s.rooms[p]
				if r.kind=="post" and p.x in [0,4,8]: r.kind="generator"
				if r.kind=="post" and p.x in [2,6,-6]: r.kind="dorm"
				r.scp=""
			load_site.s.auto=false
			m.restore(load_site.s)
			m.Infra.power(m)
			m.s.speed=1
			game.frame_site()
		var timings=[]
		for i in 200:
			var begin=Time.get_ticks_usec()
			m.tick()
			timings.append(Time.get_ticks_usec()-begin)
		timings.sort()
		print("tick + Motion ",pair," avg us ",float(timings.reduce(func(x,y):return x+y))/200.0," p95 us ",timings[189]," p99 ",timings[197]," max ",timings[-1])
		assert(m.s.people.size()==pair[1])
		if DisplayServer.get_name()=="headless": continue
		for mode in ["2D","section"]:
			if mode=="section": game.toggle_section()
			for j in 24: await process_frame
			var times=[]
			var last=Time.get_ticks_usec()
			var start=last
			for j in 100:
				await process_frame
				var now=Time.get_ticks_usec()
				times.append(now-last)
				last=now
			times.sort()
			print(mode," ",pair," FPS %.1f mean ms %.2f p95 ms %.2f engine MiB %.1f calls %d p99 %.2f long %d"%[1e8/(last-start),(last-start)/1e5,times[94]/1e3,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),times[98]/1e3,times.filter(func(x):return x>16667).size()])
			if mode=="section": game.toggle_section()
	print("PASS v2 benchmark")
	quit()
