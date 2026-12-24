extends Control

signal tapped(cell: Vector2i)
const TILE := Vector2(80, 44)
var sim
var center := Vector2.ZERO
var zoom := 2.45
var touches := {}
var origin := Vector2.ZERO
var moved := false
var preview = null
var valid := false

func focus_at(cell: Vector2i):
	center = Vector2(cell)*TILE
	clamp_camera()

func clamp_camera():
	var bound = (Vector2(sim.LIMIT)+Vector2(1.5,1.5))*TILE
	var extent = (bound-size*0.5/zoom).max(Vector2.ZERO)
	center = center.clamp(-extent,extent)
	queue_redraw()

func to_world(point: Vector2) -> Vector2:
	return (point-size*0.5)/zoom+center

func scale_at(point: Vector2, factor: float):
	var before := to_world(point)
	zoom = clampf(zoom*factor, minf(size.x/2800,size.y/1056), 7.0)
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
	var a := Vector2i((to_world(Vector2.ZERO)/TILE).round()).max(-sim.LIMIT)
	var b := Vector2i((to_world(size)/TILE).round()).min(sim.LIMIT)
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			var p := Vector2i(x,y)
			var box := Rect2(Vector2(p)*TILE-TILE/2,TILE)
			draw_rect(box.grow(-0.5),Color("101c28") if (x+y)%2 else Color("101a26"))
			draw_rect(Rect2(box.position-Vector2.ONE,Vector2(2,2)),Color("354756"))
			if p in sim.s.rooms:
				draw_rect(box.grow(-2),Color("37505d"))
				draw_string(ThemeDB.fallback_font,box.position+Vector2(4,25),sim.s.rooms[p].kind,0,72,10)
			if preview == p:
				draw_rect(box.grow(-1),Color("46ecc5") if valid else Color("ff6255"),false,2)
