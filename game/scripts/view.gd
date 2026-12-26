extends "res://scripts/fixtures.gd"

signal inspected(id: int)
signal tapped(cell: Vector2i)
var center := Vector2(0,-18)
var eye := center
var travelling := false
var touches := {}
var origin := Vector2.ZERO
var moved := false
var cutaway
var ghost = ""
var preview = null
var preview_height=1
var preview_span=1
var valid := false

func focus_at(cell: Vector2i, instant=false):
	follow=0
	center = Vector2(cell)*TILE
	clamp_camera(instant)

func camera_frame(delta: float):
	if follow:
		var pose=motion.poses.get(follow)
		if pose:
			center=(pose.at(motion.alpha)-Vector2(0,13))/PX
			clamp_camera(false)
		else: follow=0
	if not travelling:
		return
	# Interpolate the projected origin to keep a pinched or wheeled point fixed.
	var gain=1.0-exp(-delta*(46.0 if touches else 16.0))
	var origin=(eye*lens).lerp(center*zoom,gain)
	lens=lerpf(lens,zoom,gain)
	eye=origin/lens
	if eye.distance_to(center)*zoom<0.05 and absf(zoom-lens)*size.x<0.05:
		eye=center
		lens=zoom
		travelling=false
	queue_redraw()

func clamp_camera(instant=true):
	var half = size*0.5/zoom
	var side = maxf(0,(sim.LIMIT.x+1.5)*TILE.x-half.x)
	var lo = sim.top_floor*TILE.y-184
	var hi = (sim.bottom_floor+1.5)*TILE.y
	center.x = clampf(center.x,-side,side)
	center.y = clampf(center.y,lo+half.y,hi-half.y) if hi-lo>2*half.y else (hi+lo)/2
	travelling=not instant
	if instant:
		eye=center
		lens=zoom
	queue_redraw()

func to_world(point: Vector2) -> Vector2:
	return (point-size*0.5)/lens+eye

func focus_approach():
	var span = 380.0
	for enemy in sim.s.raiders:
		span = maxf(span,enemy.get("approach",0)*28.0)
	zoom = minf(2.2,(size.x-60)/(span+120))
	center = Vector2(-span*0.5,sim.top_floor*TILE.y-37)
	clamp_camera(false)

func scale_at(point: Vector2, factor: float):
	var before := (point-size*0.5)/zoom+center
	zoom = clampf(zoom*factor, minf(size.x/2800,(size.y-150)/1180), 11.0)
	center=before-(point-size*0.5)/zoom
	clamp_camera(false)

func finger(id: int, point: Vector2, down: bool):
	if down:
		if touches.is_empty():
			if travelling:
				center=eye
				zoom=lens
				travelling=false
			origin = point
			moved = false
		else:
			moved = true
		touches[id] = point
	elif touches.has(id):
		touches.erase(id)
		if not no_hud and touches.is_empty() and not moved and origin.distance_to(point) < 9:
			if sim and not building and lens>=1.6:
				var nearest=21.0
				var who=0
				for a in sim.s.people:
					if a.hp<=0:
						continue
					var pose=motion.get_pose(sim,a)
					var target=(pose.at(motion.alpha)-Vector2(0,12))/PX
					var dist=cutaway.projections.get(a.id,Vector2.INF).distance_to(point) if cutaway else target.distance_to(to_world(point))*lens
					if dist<nearest:
						who=a.id
						nearest=dist
				if who:
					inspected.emit(who)
					return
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
		follow=0
		center -= (point-last)/zoom
		clamp_camera(false)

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
			var p=Vector2i((to_world(event.position)/TILE).round())
			if p!=hovered:
				hovered=p
				queue_redraw()


func visible_at(p,a,b):
	return p.x>=a.x-1 and p.x<=b.x+1 and p.y>=a.y-1 and p.y<=b.y+1

func halo(p,base):
	var rooms=sim.s.rooms
	if not rooms.has(p+Vector2i.DOWN):
		draw_rect(Rect2(base+Vector2(-4,77),Vector2(148,7)),Color("1111109a"))
		draw_rect(Rect2(base+Vector2(-3,77),Vector2(146,3)),Color("484743"))
		for i in [3,65,123]:
			draw_rect(Rect2(base+Vector2(i,80),Vector2(14,3)),Color("343330"))
	for dx in [-1,1]:
		if not rooms.has(p+Vector2i(dx,0)):
			var edge=base+Vector2(-6 if dx<0 else 140,0)
			draw_rect(Rect2(edge+Vector2(4*dx,0),Vector2(8,78)),Color("181914a0"))
			draw_rect(Rect2(edge,Vector2(6,80)),Color("43413d"))
			draw_rect(Rect2(edge+Vector2(2,0),Vector2(2,73)),Color("262723"))
			for j in [3,24,47,68]:
				draw_rect(Rect2(edge+Vector2(0,j),Vector2(6,2)),Color("626058"))
	if p.y>sim.top_floor and not rooms.has(p+Vector2i.UP):
		draw_rect(Rect2(base-Vector2(1,6),Vector2(142,6)),Color("141617"))
		draw_rect(Rect2(base-Vector2(0,6),Vector2(140,2)),Color("56524b"))

func plaque(base,r,id):
	var title = "SCP-"+id if id else sim.C.ROOMS[r.kind][0].to_upper()
	var location=base+Vector2(0,75)
	if r.kind=="safe" and sim.s.get("v2",false) and not id: title="КАМЕРА"
	var ink=art.accent(sim.sector(r.kind))
	if lens>=0.95 and sim.s.get("core",false) or lens>=1.55:
		var tag=("%03d   "%r.id if lens>=2.6 else "")+title
		var sz=7 if lens>=2.9 else 8
		var w=ThemeDB.fallback_font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
		draw_rect(Rect2(location+Vector2(66-w/2,-7),Vector2(w+8,9)),Color("161919"))
		draw_string(ThemeDB.fallback_font,location,tag,HORIZONTAL_ALIGNMENT_CENTER,140,sz,ink)
	elif id and lens>=0.95:
		draw_rect(Rect2(location+Vector2(44,-8),Vector2(52,10)),Color("161919"))
		draw_string(ThemeDB.fallback_font,location,title,HORIZONTAL_ALIGNMENT_CENTER,140,9,ink)
	if r.level>1:
		for i in r.level:
			draw_rect(Rect2(base+Vector2(102+i*4,71),Vector2(2,3)),ink)

func _draw():
	if cutaway: return
	if not sim:
		return
	draw_set_transform(size*0.5-eye*lens,0,Vector2.ONE*lens/PX)
	var a=Vector2i((to_world(Vector2.ZERO)/TILE).round()).max(Vector2i(-sim.LIMIT.x,sim.top_floor))
	var b=Vector2i((to_world(size)/TILE).round()).min(Vector2i(sim.LIMIT.x,sim.bottom_floor))
	landscape()
	effects=0
	busy.clear()
	detail=mini(quality,2 if lens>=2.4 else 1 if lens>=1.15 else 0)
	workers.clear()
	population.clear()
	supply.clear()
	var s=sim.s
	for unit in s.people:
		if unit.hp>0 and (detail or layer==4 or unit.working):
			if layer==4 and not unit.has("ride") and unit.get("approach",0)<=0:
				population[unit.pos]=population.get(unit.pos,0)+1
			if unit.working:
				var work=s.tasks.get(unit.id,{}).get("type","")
				if work=="care": supply[unit.pos]=true
				if work in ["repair","project"]: workers[unit.pos]=work
				busy[unit.pos]=true
	var zones={}
	var hazards={}
	for e in s.events.values():
		if s.rooms[e.home].zone:
			zones[s.rooms[e.home].zone]=true
		hazards[e.pos]=true
		for p in e.spread:
			hazards[p]=true
	var lifts=[]
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			var p=Vector2i(x,y)
			var base=Vector2(p)*UNIT-Vector2(70,38)
			var box=Rect2(base,UNIT)
			if p in s.rooms:
				var r=s.rooms[p]
				halo(p,base)
				var alarm=p.y in s.get("hot",{}) or s.siren or s.alert or p in hazards or r.zone in zones
				var id=r.scp if not r.scp in s.stolen else ""
				if s.get("study",{}).get("carrying",false) and id==s.study.id: id=""
				if s.get("shipments",{}).get(id,{}).get("loaded",false): id=""
				var key=id if id else r.kind
				draw_texture(art.frames[key][r.id%2+int(alarm)*2],base)
				if r.kind in ["generator","backup"]:
					for dx in [21,55,89]:
						draw_rect(Rect2(base+Vector2(dx,29),Vector2(29,34)),Color("222e32"))
						draw_rect(Rect2(base+Vector2(dx+2,31),Vector2(25,30)),Color("586564"))
						for line in 5:
							draw_rect(Rect2(base+Vector2(dx+5,35+line*4),Vector2(19,2)),Color("1a292a"))
						draw_rect(Rect2(base+Vector2(dx+6,56),Vector2(8,3)),Color("9ce5a2") if r.kind=="generator" or s.get("grid",{}).get("backup",false) else Color("f5bc50"))
				if r.kind=="dorm" and lens<1.15:
					for dx in [20,76]:
						for dy in [31,51]:
							draw_rect(Rect2(base+Vector2(dx,dy),Vector2(45,12)),Color("4e666e"))
							draw_rect(Rect2(base+Vector2(dx,dy),Vector2(45,4)),Color("9eb5b6"))
							draw_rect(Rect2(base+Vector2(dx+1,dy-2),Vector2(12,5)),Color("ded8c4"))
							for leg in [0,43]:
								draw_rect(Rect2(base+Vector2(dx+leg,dy-6),Vector2(2,20)),Color("282f2e"))
				if r.kind=="stairs":
					for step in 13:
						draw_rect(Rect2(base+Vector2(12+step*8,60-step*4),Vector2(10,4)),Color("b8bca9"))
				if id:
					machine(base,id,id in s.events or (id=="914" and p in busy),id in s.events)
				if r.get("isolated",false):
					draw_rect(Rect2(base+Vector2(44,35),Vector2(51,3)),Color("cf8842"))
				if r.kind=="gate":
					sealed(p,base)
				if r.kind=="lift":
					lifts.append(p)
				if lens>=1.15:
					instruments(p,base,r,alarm)
				if lens>=0.95:
					entry_door(p,base,r)
				if alarm and (dim or int(motion.clock*4)%2==0):
					for dx in [6,128]:
						draw_rect(Rect2(base+Vector2(dx,13),Vector2(6,3)),Color("ffb378"))
						draw_rect(Rect2(base+Vector2(dx-5,10),Vector2(16,10)),Color("ff60242d"))
				if not r.get("powered",true):
					draw_rect(box,Color("07122092"))
				if r.wear==1:
					draw_rect(Rect2(base+Vector2(120,16),Vector2(5,5)),Color("d9a241"))
				if r.broken:
					damage(base,r)
				if not no_hud:
					plaque(base,r,id)
					overlay(p,base,r,alarm)
			elif p in sim.upper:
				draw_rect(box,Color("35414b"))
				for i in 5:
					draw_rect(Rect2(base+Vector2(i*28,0),Vector2(3,77)),Color("566573"))
				draw_rect(box.grow(-4),Color("a59c76"),false,1)
			elif building:
				draw_rect(box.grow(-1),Color("cccab43f"),false,1)
				draw_rect(Rect2(base-Vector2(1,1),Vector2(3,3)),Color("bcb7a3a0"))
			if not no_hud and building and (preview==p or (preview!=null and preview.y-p.y in range(preview_height) and (p.x-preview.x)*(1 if preview.x>=0 else -1) in range(preview_span))):
				if ghost and not p in s.rooms:
					draw_texture(art.tiles[ghost],base,Color(1,1,1,0.65))
				draw_rect(box.grow(-1),Color("b2d994") if valid else Color("ef715e"),false,2)
	for plan in s.get("plans",{}).values():
		for q in plan.area:
			if visible_at(q,a,b):
				var area=Rect2(Vector2(q)*UNIT-Vector2(70,38),UNIT)
				draw_rect(area,Color("578fc552"))
				draw_rect(area.grow(-2),Color("86caff"),false,2)
	for project in s.get("projects",{}).values():
		for q in project.get("area",project.cells):
			if visible_at(q,a,b):
				var corner=Vector2(q)*UNIT-Vector2(70,38)
				if not project.upgrade:
					draw_texture(art.tiles[project.kind],corner,Color("b8daff72"))
					draw_rect(Rect2(corner,UNIT),Color("efbb60"),false,1)
				if project.work>0 and not project.upgrade:
					for x in [9,122]:
						block(corner,x,15,5,50,IRON)
						for y in range(16,65,8):
							block(corner,x,y,5,3,BRASS)
					for i in 3:
						draw_line(corner+Vector2(13+36*i,62),corner+Vector2(49+36*i,19),ASH,2)
						draw_line(corner+Vector2(13+36*i,19),corner+Vector2(49+36*i,62),STEEL,1)
				if no_hud: continue
				draw_rect(Rect2(corner+Vector2(4,5),Vector2(132,4)),Color("252626"))
				draw_rect(Rect2(corner+Vector2(4,5),Vector2(132*minf(1,project.work/project.duration),4)),Color("ffcc61"))
	for p in lifts:
		cabin(p,Vector2(p)*UNIT-Vector2(70,38))
	for e in s.events.values():
		if e.id=="871":
			for p in e.spread:
				if visible_at(p,a,b):
					item(e.id,Vector2(p)*UNIT+Vector2(-22,26))
					item(e.id,Vector2(p)*UNIT+Vector2(11,26))
		if not visible_at(e.pos,a,b):
			continue
		var pos=Vector2(e.pos)*UNIT+Vector2(0,12)
		if e.id=="018":
			pos=motion.ball(sim,e)
			item(e.id,pos)
		elif e.id=="500":
			item(e.id,pos+Vector2(22,14))
		if no_hud: continue
		var bar=Vector2(e.pos)*UNIT-Vector2(22,34)
		draw_rect(Rect2(bar,Vector2(44,3)),Color("3b2020"))
		draw_rect(Rect2(bar,Vector2(44*clampf(e.amount/sim.C.OBJECTS[e.id][7],0,1),3)),Color("ed6849"))
	for enemy in s.raiders:
		if enemy.get("approach",0)<=0 and (enemy.has("ride") or visible_at(enemy.pos,a,b)):
			actor(enemy)
	for unit in s.people:
		if unit.hp>0 and (unit.has("ride") or visible_at(unit.pos,a,b)):
			actor(unit)
			if s.get("study",{}).get("carrying",false) and unit.id==s.study.porter:
				item(s.study.id,motion.get_pose(sim,unit).at(motion.alpha)+Vector2(11,-12))
	if s.get("study",{}).get("carrying",false) and not s.study.porter:
		item(s.study.id,Vector2(s.study.parcel)*UNIT+Vector2(0,20))
	for cargo in s.get("shipments",{}):
		var shipment=s.shipments[cargo]
		if shipment.loaded:
			var courier=motion.poses.get(shipment.porter)
			item(cargo,courier.at(motion.alpha)+Vector2(11,-12) if courier else Vector2(shipment.pos)*UNIT+Vector2(0,20))
	for uid in s.get("bodies",{}):
		var body=s.bodies[uid]
		if not body.stored and visible_at(body.pos,a,b):
			var carrier=motion.poses.get(body.carrier)
			var place=carrier.at(motion.alpha) if carrier else Vector2(body.pos)*UNIT+motion.FEET
			figure(body.role,uid,133,place)
	for f in motion.fallen:
		if f.id in s.get("bodies",{}): continue
		if visible_at(Vector2i((f.pos/UNIT).round()),a,b):
			figure(f.role,f.id,128+clampi(int((motion.clock-f.time)*10),0,5),f.pos)
