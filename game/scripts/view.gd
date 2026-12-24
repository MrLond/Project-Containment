extends Control

signal tapped(cell: Vector2i)
const TILE := Vector2(80, 44)
var art = preload("res://scripts/art.gd").new()
var debug_routes = false
var sim
var sky = preload("res://scripts/surface.gd").new()
var center := Vector2(0,-18)
var zoom := 2.45
var touches := {}
var origin := Vector2.ZERO
var moved := false
var ghost = ""
var preview = null
var valid := false

func focus_at(cell: Vector2i):
	center = Vector2(cell)*TILE
	clamp_camera()

func clamp_camera():
	var half = size*0.5/zoom
	var side = maxf(0,(sim.LIMIT.x+1.5)*TILE.x-half.x)
	var lo = sim.top_floor*TILE.y-184
	var hi = (sim.bottom_floor+1.5)*TILE.y
	center.x = clampf(center.x,-side,side)
	center.y = clampf(center.y,lo+half.y,hi-half.y) if hi-lo>2*half.y else (hi+lo)/2
	queue_redraw()

func to_world(point: Vector2) -> Vector2:
	return (point-size*0.5)/zoom+center

func focus_approach():
	var span = 380.0
	for enemy in sim.s.raiders:
		span = maxf(span,enemy.get("approach",0)*28.0)
	zoom = minf(2.2,(size.x-60)/(span+120))
	center = Vector2(-span*0.5,sim.top_floor*TILE.y-37)
	clamp_camera()

func scale_at(point: Vector2, factor: float):
	var before := to_world(point)
	zoom = clampf(zoom*factor, minf(size.x/2800,(size.y-150)/1180), 7.0)
	center += before-to_world(point)
	clamp_camera()

func finger(id: int, point: Vector2, down: bool):
	if down:
		if touches.is_empty():
			origin = point
			moved = false
		else:
			moved = true
		touches[id] = point
	elif touches.has(id):
		touches.erase(id)
		if touches.is_empty() and not moved and origin.distance_to(point) < 9:
			tapped.emit(Vector2i((to_world(point)/TILE).round()))

func drag(id: int, point: Vector2):
	if not touches.has(id):
		return
	var last: Vector2 = touches[id]
	touches[id] = point
	if touches.size() == 2:
		var other: Vector2 = touches.values()[1 if touches.keys()[0] == id else 0]
		scale_at(other,point.distance_to(other)/maxf(1,last.distance_to(other)))
	elif touches.size() == 1 and (moved or point.distance_to(origin) >= 9):
		moved = true
		center -= (point-last)/zoom
		clamp_camera()

func _gui_input(event):
	if event is InputEventScreenTouch:
		if event.canceled:
			moved = true
		finger(event.index,event.position,event.pressed)
	elif event is InputEventScreenDrag:
		drag(event.index,event.position)
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton:
			if event.button_index in [1,2,3]:
				finger(-1,event.position,event.pressed)
			elif event.pressed and event.button_index in [4,5]:
				scale_at(event.position,1.2 if event.button_index == 4 else 1/1.2)
		elif event is InputEventMouseMotion:
			drag(-1,event.position)

func _draw():
	if not sim:
		return
	draw_set_transform((size*0.5-center*zoom).round(),0,Vector2.ONE*zoom)
	var road = (sim.top_floor-1)*TILE.y
	if to_world(Vector2.ZERO).y < road+22:
		draw_texture(sky.texture,Vector2(-sky.HALF,road-sky.SKY))
		if sim.s.raiders or sim.s.alert:
			var flash = Color("ff5348") if int(sim.s.time*4)%2 else Color("891f2e")
			draw_rect(Rect2(-13,road-27,26,3),flash)
		for enemy in sim.s.raiders:
			if enemy.get("approach",0)>0:
				var pos = Vector2(-enemy.approach*28,road).round()
				var frame = 1+int(sim.s.time*6+enemy.id)%2
				draw_texture_rect(art.sprites.raid[frame],Rect2(pos-Vector2(7,16),Vector2(14,16)),false)
				draw_rect(Rect2(pos-Vector2(3,21),Vector2(6,2)),Color("ff6856"))
				draw_rect(Rect2(pos-Vector2(1,19),Vector2(2,2)),Color("ff6856"))
	var a := Vector2i((to_world(Vector2.ZERO)/TILE).round()).max(Vector2i(-sim.LIMIT.x,sim.top_floor))
	var b := Vector2i((to_world(size)/TILE).round()).min(Vector2i(sim.LIMIT.x,sim.bottom_floor))
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			var p := Vector2i(x,y)
			var box := Rect2(Vector2(p)*TILE-TILE/2,TILE)
			draw_texture_rect(art.stones[posmod(x*31+y*11+x*y,8)],box,false)
			if p in sim.s.rooms:
				var r = sim.s.rooms[p]
				if not sim.s.rooms.has(p+Vector2i.UP):
					var stripe = art.accent(sim.sector(r.kind))
					draw_rect(Rect2(box.position-Vector2(0,3),Vector2(80,3)),Color("1c3041"))
					for i in 4:
						draw_rect(Rect2(box.position+Vector2(4+i*20,-4),Vector2(13,2)),Color("3c5061"))
					if zoom>=1.15:
						var title = ("SCP-"+r.scp if r.scp else sim.C.ROOMS[r.kind][0].to_upper())
						draw_set_transform(((box.position+Vector2(0,-6)-center)*zoom+size*0.5).round(),0,Vector2.ONE*zoom/4)
						draw_string(ThemeDB.fallback_font,Vector2.ZERO,title,HORIZONTAL_ALIGNMENT_CENTER,320,24,stripe)
						draw_set_transform((size*0.5-center*zoom).round(),0,Vector2.ONE*zoom)
				draw_texture_rect(art.tiles[r.kind],box,false)
				if r.scp and r.scp not in sim.s.events and r.scp not in sim.s.stolen:
					item(r.scp,box.position+Vector2(40,33))
				if sim.blocked(p):
					draw_rect(box.grow(-1),Color("ffb64d"),false,1)
				if r.kind == "gate":
					for q in sim.links[p]:
						if sim.blocked(q):
							draw_rect(Rect2(box.position+Vector2(24,12),Vector2(30,25)),Color("a53042"))
				if r.broken:
					draw_string(ThemeDB.fallback_font,box.position+Vector2(7,22),"!",0,12,11,Color("ff5548"))
				var alarm = sim.s.siren or sim.s.alert
				for e in sim.s.events.values():
					if e.pos == p or (r.zone and r.zone == sim.s.rooms[e.home].zone) or p in e.spread:
						alarm = true
				if alarm:
					draw_rect(box,Color(1,0.12,0.08,0.15+0.12*sin(sim.s.time*6)))
					draw_rect(Rect2(box.position+Vector2(30,4),Vector2(20,2)),Color("ff463f"))
				for i in r.level:
					draw_rect(Rect2(box.position+Vector2(67-i*4,40),Vector2(3,1)),Color("cbe9ff"))
			if preview == p:
				if ghost and not p in sim.s.rooms:
					draw_texture_rect(art.tiles[ghost],box,false,Color(1,1,1,0.65))
				draw_rect(box.grow(-1),Color("46ecc5") if valid else Color("ff6255"),false,2)
	for e in sim.s.events.values():
		if e.id == "871":
			for p in e.spread:
				item(e.id,Vector2(p)*TILE+Vector2(0,14))
		var pos = Vector2(e.pos)*TILE+Vector2(0,8)
		if e.id == "018":
			pos = Vector2(e.prev if e.prev != sim.NONE else e.pos).lerp(Vector2(e.pos),clampf(1-e.delay,0,1))*TILE+Vector2(0,8-absf(sin(e.age*8))*16)
		item(e.id,pos)
		draw_rect(Rect2(pos-Vector2(12,21),Vector2(24*minf(1,e.amount/sim.C.OBJECTS[e.id][7]),2)),Color("ff7862"))
	for enemy in sim.s.raiders:
		if enemy.get("approach",0)>0:
			continue
		person(enemy)
		if enemy.loot:
			item(enemy.loot,Vector2(enemy.pos)*TILE+Vector2(0,-2))
	for actor in sim.s.people:
		if actor.hp > 0 and contains(actor.pos,a,b):
			person(actor)

func contains(p,a,b):
	return p.x >= a.x-1 and p.y >= a.y-1 and p.x <= b.x+1 and p.y <= b.y+1

func item(id, foot):
	var texture = art.sprites[id]
	var extent = {"500":Vector2(8,8),"914":Vector2(21,18),"018":Vector2(7,7),"012":Vector2(8,11),"871":Vector2(11,10)}[id]
	draw_texture_rect(texture,Rect2(foot-Vector2(extent.x*0.5,extent.y),extent),false)

func person(actor):
	var start = Vector2(actor.pos)*TILE
	var point = start.lerp(Vector2(actor.next)*TILE,actor.progress)+Vector2((actor.id*17)%47-23,15)
	var frame = 0
	if actor.progress > 0:
		frame = 1+int(sim.s.time*6)%2
	elif actor.working and int(sim.s.time*3)%2:
		frame = 3
	var rect = Rect2(point.round()-Vector2(7,16),Vector2(14,16))
	if actor.facing < 0:
		rect.size.x = -14
	draw_texture_rect(art.sprites[actor.role][frame],rect,false)
	var max_hp = sim.C.STAFF[actor.role][4] + (30*sim.s.training[1] if actor.role == "guard" else 0) if actor.role != "raid" else 42+mini(32,sim.day()*2)
	if actor.hp < max_hp:
		draw_rect(Rect2(point-Vector2(6,20),Vector2(12,1)),Color("6b3539"))
		draw_rect(Rect2(point-Vector2(6,20),Vector2(12*maxf(0,actor.hp/max_hp),1)),Color("75ebae"))
	if actor.working:
		draw_rect(Rect2(point-Vector2(2,19),Vector2(4,1)),Color("77ffde"))
	if actor.shot > 0:
		draw_rect(Rect2(point+Vector2(7*actor.facing-2,-9),Vector2(5,2)),Color("ffe881"))
	if debug_routes:
		var p = actor.pos
		for i in 32:
			if p == actor.goal:
				break
			var q = sim.step(p,actor.goal,actor.role=="mtf")
			if q == sim.NONE:
				break
			draw_line(Vector2(p)*TILE,Vector2(q)*TILE,Color("76ffca"),0.5)
			p = q
