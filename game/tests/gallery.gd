extends SceneTree

var game
var m
var v
var folder="res://../build/gallery/"
func _initialize():
	call_deferred("run")

func capture(title,z,point):
	v.zoom=z
	v.center=point
	v.clamp_camera()
	game.refresh()
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var path=ProjectSettings.globalize_path(folder+title+".png")
		assert(root.get_texture().get_image().save_png(path)==OK)
	print(title," ",root.size)

func build_row(x,y,kinds,dir=1):
	for k in kinds:
		var err=m.build(Vector2i(x,y),k)
		assert(err.is_empty(),err+" "+k)
		x+=dir

func run():
	if DisplayServer.get_name()!="headless":
		assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK)
	game=preload("res://scenes/game.tscn").instantiate()
	game.testing=true
	root.add_child(game)
	m=game.sim
	v=game.view
	m.s.speed=0
	m.rng.seed=1234
	m.s.seed_state=m.rng.state
	var mobile=OS.get_cmdline_user_args().has("mobile")
	if not mobile:
		await capture("01-initial",2.55,Vector2(0,-18))
	m.s.cash=240000.0
	build_row(-2,0,["lift","control","hall"],-1)
	build_row(2,0,["safe","safe_hall","safe","gate"])
	build_row(-2,1,["lift","lab","hall","post","gate","euclid","euclid","gate"])
	build_row(-3,1,["block","lab"],-1)
	build_row(-2,2,["lift","block","gate","keter","keter_hall","gate","barracks"])
	build_row(-3,2,["barracks","post"],-1)
	build_row(-2,3,["lift","hall","control","post"])
	for id in ["914","500","018","012","871"]:
		assert(not m.acquire(id))
	for role in ["science","science","d","guard","guard","guard","mtf"]:
		assert(not m.staff(role))
	m.s.speed=1
	m.advance(11)
	m.s.speed=0
	game.toast.text=""
	game.toast.visible=false
	if mobile:
		await capture("15-mobile",1.56,Vector2(29,36))
		game.card("914")
		await capture("16-mobile-record",2.2,Vector2(180,23))
		print("PASS mobile")
		quit()
		return
	await capture("02-developed",1.55,Vector2(12,37))
	await capture("03-overview",1.05,Vector2(35,47))
	await capture("04-maximum",7,Vector2(160,0))
	await capture("05-lab",5.5,Vector2(-80,44))
	await capture("06-security",5.5,Vector2(-80,0))
	await capture("07-storage",3.55,Vector2(240,0))
	await capture("08-euclid",4.65,Vector2(280,44))
	await capture("09-keter",4.6,Vector2(80,88))
	game.open_menu("scp")
	await capture("10-archive",2.1,Vector2(148,35))
	game.card("018")
	await capture("11-record",3.55,Vector2(294,42))
	game.close()
	game.chosen=Vector2i(2,3)
	game.prepare("gate")
	await capture("12-placement",1.89,Vector2(137,77))
	game.close()
	var state=m.s.duplicate(true)
	assert(not m.Inc.breach(m,"914"))
	assert(not m.Response.command(m,"lock",m.s.rooms[Vector2i(2,0)].zone))
	assert(m.blocked(Vector2i(2,0)))
	m.s.speed=1
	m.advance(2.2)
	m.s.speed=0
	await capture("13-incident",3.35,Vector2(159,5))
	m.restore(state.duplicate(true))
	v.reset_fx()
	assert(not m.Raid.launch(m))
	m.s.speed=1
	m.advance(8.4)
	m.s.speed=0
	await capture("14-raid",2.52,Vector2(-94,-26))
	m.s.speed=1
	m.advance(3.7)
	m.s.speed=0
	await capture("17-defense",3.2,Vector2(-35,0))
	m.restore(state.duplicate(true))
	v.reset_fx()
	assert(not m.Inc.breach(m,"012"))
	assert(not m.Inc.breach(m,"018"))
	m.s.speed=1
	m.advance(1.9)
	m.s.speed=0
	await capture("18-euclid-alert",3.9,Vector2(280,44))
	print("PASS gallery")
	quit()
