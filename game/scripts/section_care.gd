extends RefCounted

# A visual record survives removal of the living actor. The simulation owns pickup.
var remains={}
var aid={}

func update(scene,s,motion,dt):
	var bodies=s.get("bodies",{})
	if bodies or motion.fallen or remains:
		var active={}
		for f in motion.fallen:
			var origin=Vector3(f.pos.x,-f.pos.y,0.28)/scene.UNIT
			place(scene,f.id,f.role,origin,smoothstep(0,0.52,motion.clock-f.time),dt)
			active[f.id]=true
		for id in bodies:
			var b=bodies[id]
			if b.stored or id in active: continue
			var at=Vector3(b.pos.x*8,-b.pos.y*4.4-scene.PathTrack.FOOT,0.34)
			if b.carrier in scene.tracks:
				at=scene.tracks[b.carrier].point+Vector3(0.52,0.62,0.08)
			elif id in remains:
				at=remains[id].position-Vector3(0,0.23,0)
			place(scene,id,b.role,at,1.0,dt)
			active[id]=true
		for id in remains.keys():
			if id not in active:
				remains[id].queue_free()
				remains.erase(id)
	# Tilt a patient only for an active paired evacuation. Never steer either NPC.
	var paired={}
	for uid in aid.keys():
		if uid not in scene.actors: aid.erase(uid)
	for injured in scene.view.sim.ops.injured:
		var uid=injured.id
		if uid not in s.tasks: continue
		var job=s.tasks[uid]
		if job.type!="patient" or uid not in scene.tracks: continue
		var patient=motion.poses[uid].unit
		var medic=patient.get("carrier",0)
		var present=medic in scene.tracks and s.tasks.get(medic,{}).get("target")==uid
		if present and scene.tracks[uid].point.distance_to(scene.tracks[medic].point)<2.1:
			if patient.pos!=patient.goal:
				paired[uid]=true
				aid[uid]=move_toward(aid.get(uid,0.0),1,dt*4)
	for uid in aid.keys():
		if uid not in paired:
			aid[uid]=move_toward(aid[uid],0,dt*5)
		scene.actors[uid].rotation.z=aid[uid]*0.83
		if aid[uid]<=0: aid.erase(uid)

func place(scene,id,role,at,fraction,dt):
	var dest=at+Vector3(0,lerpf(0.95,0.23,fraction),0)
	if id not in remains:
		var b=Sprite3D.new()
		b.pixel_size=0.0113
		b.texture=scene.people.paint(role,id%4,122,0,false,true,false)
		b.position=dest
		scene.add_child(b)
		remains[id]=b
	var sprite=remains[id]
	sprite.position=sprite.position.move_toward(dest,dt*13)
	sprite.rotation.z=fraction*PI*0.5
