extends SceneTree

const LoadWorld = preload("res://tests/load_world.gd")

func _initialize():
	for pair in [[50,100],[100,250],[200,500]]:
		var m = LoadWorld.world(pair[0],pair[1])
		m.advance(4.0)
		var timings = []
		var total = 0
		for i in 250:
			var start = Time.get_ticks_usec()
			m.tick()
			var dt = Time.get_ticks_usec()-start
			total += dt
			timings.append(dt)
		timings.sort()
		print(pair," avg us ",total/250.0," p95 ",timings[237]," max ",timings.back())
		m.Raid.launch(m)
		m.advance(m.C.APPROACH-0.1)
		for id in ["871","012","018"]:
			m.Inc.breach(m,id)
		assert(m.s.raiders and m.s.events.size()==3)
		var start = Time.get_ticks_usec()
		m.advance(5.0)
		print("3 events + raid avg us ",(Time.get_ticks_usec()-start)/50.0)
	print("PASS stress")
	quit()
