extends SceneTree
const LoadWorld=preload("res://tests/load_world.gd")
func _initialize():
	for pair in [[50,100],[100,250],[200,500]]:
		var m=LoadWorld.world(pair[0],pair[1])
		for p in m.cells:
			if m.s.rooms[p].kind=="post" and p.x%4==0:
				m.s.rooms[p].kind="generator"
				m.s.rooms[p].level=3
		m.rebuild()
		m.enable_core()
		m.advance(4)
		var timings=[]
		var total=0
		var peak=0
		var peak_info=[]
		for i in 250:
			var start=Time.get_ticks_usec()
			m.tick()
			var dt=Time.get_ticks_usec()-start
			total+=dt
			timings.append(dt)
			if dt>peak:
				peak=dt
				peak_info=[m.s.time,m.s.events.keys(),m.routes.size(),m.s.tasks.size()]
		timings.sort()
		print("Core ",pair," avg us ",total/250.0," p95 ",timings[237]," max ",timings.back()," at ",peak_info)
		assert(not m.s.end and m.s.people.size()>=pair[1])
	print("PASS Core load")
	quit()
