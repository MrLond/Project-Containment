extends SceneTree

const Atlas=preload("res://scripts/atlas.gd")
func _initialize():
	var rooms=preload("res://tests/paint/rooms.gd").new()
	var atlas=Image.create_empty(140*8,77*ceili(Atlas.ROOMS.size()/2.0),false,Image.FORMAT_RGBA8)
	for i in Atlas.ROOMS.size():
		for v in 4:
			var img=rooms.build(Atlas.ROOMS[i],v%2,v>=2)
			atlas.blit_rect(img,Rect2i(0,0,140,77),Vector2i((i%2*4+v)*140,floori(i/2.0)*77))
	assert(atlas.save_png("res://assets/rooms.png")==OK)
	var details=Image.create_empty(256,64,false,Image.FORMAT_RGBA8)
	details.blit_rect(rooms.cabin(),Rect2i(0,0,68,49),Vector2i.ZERO)
	for i in 4:
		details.blit_rect(rooms.wheel(i),Rect2i(0,0,19,19),Vector2i(70+i*20,0))
	var items=preload("res://tests/paint/items.gd").new()
	for j in Atlas.OBJECTS.size():
		details.blit_rect(items.stamp(Atlas.OBJECTS[j]),Rect2i(0,0,24,20),Vector2i(70+j*25,22))
	assert(details.save_png("res://assets/equipment.png")==OK)
	preload("res://tests/paint/people.gd").new().bake()
	print("PASS bake")
	quit()
