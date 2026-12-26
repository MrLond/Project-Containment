extends Node3D
var art=preload("res://scripts/section_art.gd").new()
var people=preload("res://scripts/section_people.gd").new()
var cam=Camera3D.new()
var bays={}
var actors={}
var cars={}
var last=-1.0
var view
var projections={}
const UNIT=17.5

func _ready():
	cam.fov=38
	cam.far=700
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("111820")
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("abbaca")
	cam.environment.ambient_light_energy=0.65
	add_child(cam)
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-32,-18,0)
	light.light_color=Color("ebe9de")
	light.light_energy=0.65
	add_child(light)

func box(node,size,at,color):
	var b=MeshInstance3D.new()
	b.mesh=BoxMesh.new()
	b.mesh.size=size
	b.position=at
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	b.material_override=mat
	node.add_child(b)
	return b

func create(p,r,stairs_up):
	var node=Node3D.new()
	add_child(node)
	node.position=Vector3(p.x*8,-p.y*4.4-26.0/UNIT,0)
	art.bay(node,r,stairs_up)
	var lamp=OmniLight3D.new()
	lamp.position=Vector3(0,2.88,-2.74)
	lamp.omni_range=5
	node.add_child(lamp)
	var door=box(node,Vector3(1.46,2.42,0.1),Vector3(-2.62,1.21,-1.16),"606f78")
	door.visible=r.kind not in ["lift","stairs","hall"]
	box(door,Vector3(0.94,0.41,0.08),Vector3(0,0.48,0.07),"223440")
	box(door,Vector3(0.06,2.4,0.04),Vector3(0.61,0,0.07),"cec792")
	return {"stairs":stairs_up,"node":node,"lamp":lamp,"door":door,"tag":[r.id,r.kind,r.scp,r.level,r.get("height",1)]}

func ride(motion):
	for p in cars.keys():
		if p not in motion.cabins:
			cars[p].queue_free()
			cars.erase(p)
	for p in motion.cabins:
		var car=motion.cabins[p]
		if p not in cars:
			var n=Node3D.new()
			add_child(n)
			for i in [-1,1]:
				box(n,Vector3(1.42,2.65,0.14),Vector3(0,1.34,-0.34),"657681")
			box(n,Vector3(2.94,0.14,1.94),Vector3(0,0,-0.2),"ce9d4c")
			box(n,Vector3(2.94,0.14,1.94),Vector3(0,2.7,-0.2),"abbec1")
			cars[p]=n
		var n=cars[p]
		n.position=Vector3(p.x*8,-(lerpf(car.start,car.end,motion.alpha)+26)/UNIT,0)
		var gap=0.72+lerpf(car.before,car.door,motion.alpha)*1.35
		n.get_child(0).position.x=-gap
		n.get_child(1).position.x=gap

func _process(_delta):
	if not view: return
	var motion=view.motion
	var s=view.sim.s
	var dt=clampf(motion.clock-last,0,0.25)
	last=motion.clock
	cam.position=Vector3(view.eye.x/10,-view.eye.y/10,view.size.y/(20*view.lens*tan(deg_to_rad(cam.fov*0.5))))
	var opens={}
	for p in bays.keys():
		var r=s.rooms.get(p)
		if not r or bays[p].tag!=[r.id,r.kind,r.scp,r.level,r.get("height",1)]:
			bays[p].node.queue_free()
			bays.erase(p)
	for p in s.rooms:
		var r=s.rooms[p]
		var dx=absf(p.x*8-cam.position.x)-view.size.x/(20*view.lens)
		var dy=absf(-p.y*4.4-cam.position.y)-view.size.y/(20*view.lens)
		if dx>9 or dy>6:
			if p in bays: bays[p].node.visible=false
			continue
		var stairs_up=r.kind=="stairs" and s.rooms.get(p+Vector2i.UP,{}).get("kind")=="stairs"
		if p in bays and bays[p].stairs!=stairs_up:
			bays[p].node.queue_free()
			bays.erase(p)
		if p not in bays: bays[p]=create(p,r,stairs_up)
		var bay=bays[p]
		bay.node.visible=true
		var alarm=s.alert or p.y in s.get("hot",{}) or r.broken
		bay.lamp.light_color=Color("ff5835" if alarm else "ffddac" if r.kind in ["shop","generator","dorm"] else "d1f3ff")
		bay.lamp.light_energy=(1.7+sin(last*5)*0.65 if alarm else 1.15) if r.get("powered",true) else 0.03
		bay.lamp.visible=view.quality>0 and view.lens>1
	ride(motion)
	projections.clear()
	for id in actors.keys():
		if id not in motion.poses:
			actors[id].queue_free()
			actors.erase(id)
	for id in motion.poses:
		var pose=motion.poses[id]
		var a=pose.unit
		var at=pose.at(motion.alpha)/UNIT
		if id not in actors:
			var b=Sprite3D.new()
			b.pixel_size=0.0113
			b.position.z=0.22
			add_child(b)
			actors[id]=b
		var sprite=actors[id]
		var inside=pose.act>0 and pose.cycles==0 and not a.has("ride")
		var target=lerpf(0.22,-1.53,a.get("depth",0)) if s.get("v2",false) else -1.53 if inside else 0.22
		var z=move_toward(sprite.position.z,target,dt*5)
		var moving=absf(z-sprite.position.z)>0.001
		if moving or inside: opens[a.pos]=true
		var sleeping=pose.act==86
		sprite.position=Vector3(at.x,-at.y+(0.30 if sleeping else 0.95),z+id%5*0.001)
		sprite.rotation.z=PI/2 if sleeping else 0.0
		sprite.flip_h=pose.direction<0
		sprite.visible=absf(at.x-cam.position.x)<view.size.x/(20*view.lens)+5 and absf(-at.y-cam.position.y)<view.size.y/(20*view.lens)+4
		if sprite.visible:
			sprite.texture=people.pose(a,pose,last,motion.alpha,moving)
			projections[id]=cam.unproject_position(sprite.position)
	for p in bays:
		var door=bays[p].door
		var slide=s.rooms[p].get("door",float(p in opens))
		door.position.x=move_toward(door.position.x,-2.62+1.5*slide,dt*5)
