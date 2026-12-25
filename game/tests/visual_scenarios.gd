extends "res://tests/visual_review.gd"
var m
var v
var seen={}
var movie
var windowed

func shot(title,p,zoom=5.0):
	if title in seen: return
	seen[title]=true
	print("CHECK ",title," t=",m.s.time)
	if not windowed: return
	game.refresh()
	game.toast.hide()
	v.zoom=zoom
	v.focus_at(p,true)
	v.motion.sample(m)
	v.queue_redraw()
	await capture(title)

func clip(id,seconds,rate=1):
	if not windowed or "--movie" not in OS.get_cmdline_user_args(): return
	v.follow=id
	v.zoom=7.8
	m.s.speed=rate
	game.hud.hide()
	v.no_hud=true
	for i in range(seconds*60):
		m.advance(1.0/60)
		v.motion.sample(m)
		v.camera_frame(1.0/60)
		v.queue_redraw()
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		movie.store_buffer(img.get_data())
		await process_frame
	m.s.speed=1
	v.no_hud=false
	game.hud.show()
	v.follow=0

func base():
	game.start(true)
	m.s.auto=false
	m.rng.seed=1234
	m.s.science=6
	m.s.cash=100000.0

func prepare(id):
	base()
	if id=="914" or id=="871":
		assert(not m.install(Vector2i(-8,0),"block"))
		assert(not m.staff("d"))
		assert(not m.staff("guard"))
	if id=="871":
		for kind in ["clinic","monitor","generator"]:
			assert(not m.install(Vector2i(3-m.cells.size(),0),kind))
		assert(not m.staff("doctor"))
		assert(not m.staff("science"))
	if id=="914":
		assert(not m.build(Vector2i(4,0),"safe",2))
		assert(not m.Foundation.accept(m,id))
		m.advance(21)
	elif id!="500":
		assert(not m.install(Vector2i(4,0),m.C.OBJECTS[id][0]))
		m.Infra.power(m)
		assert(not m.acquire(id))
	assert(not m.ops.Research.request(m,id))

func run():
	windowed=DisplayServer.get_name()!="headless"
	if windowed:
		out=ProjectSettings.globalize_path("res://../build/VisualQA/scenes/")
		DirAccess.make_dir_recursive_absolute(out)
		if "--movie" in OS.get_cmdline_user_args():
			movie=FileAccess.open("res://../.tools/visual.rgb",FileAccess.WRITE)
	game=preload("res://scenes/game.tscn").instantiate()
	game.testing=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.layout()
	m=game.sim
	v=game.view
	var copy="res://../.tools/visual-copy.bin"
	if FileAccess.file_exists(copy):
		var state=game.Save.read(copy)
		assert(state)
		m.restore(state)
		m.enable_core()
		await shot("copy",Vector2i.ZERO,1.4)
		m.advance(1)
	for id in ["500","012","018","914","871"]:
		prepare(id)
		for tick in 1150:
			m.advance(0.1)
			var t=m.s.study
			if not t: continue
			if t.stage==1 and id=="914" and t.elapsed>=2 and "convoy" not in seen:
				await shot("convoy",m.ops.people[t.guard].pos,4)
				await clip(t.subject,3)
				await clip(t.subject,1,2)
				await clip(t.subject,1,3)
			if t.stage==3 and t.elapsed>=1:
				await shot("protocol"+id,t.site,7)
				if id in ["871","914","012","018"]:
					await clip(t.members[0],1)
				if id=="500":
					var person=t.members[0]
					await clip(person,2)
					if windowed:
						for key in ["room","person","staff","research","finance","build","control","journal","options","card","scp","orders","system","dev"]:
							game.chosen=t.site
							game.subject=id
							game.person_id=person
							game.open_menu(key)
							await shot("ui-"+key,t.site,4)
							if game.list.size.x>game.scroll.size.x+1: print("OVERFLOW ",key,game.list.size,game.scroll.size)
						game.close()
						for i in 7:
							v.layer=i
							await shot("layer"+str(i),Vector2i(-1,0),2)
						v.layer=0
				break
		print(id," ",m.s.delay," ",m.s.study.get("stage",-1))
		assert("protocol"+id in seen,id)
	base()
	assert(not m.build(Vector2i(-8,0),"office"))
	m.advance(8)
	await shot("construction",Vector2i(-7,0))
	m.advance(13)
	assert(not m.staff("admin"))
	assert(not m.install(Vector2i(-9,0),"clinic"))
	assert(not m.staff("doctor"))
	assert(not m.install(Vector2i(-10,0),"shelter"))
	m.advance(12)
	m.ops.Services.damage(m,Vector2i(-4,0),2)
	m.ops.Services.harm(m,m.s.people[2],16,"Проверка")
	for i in 360:
		m.advance(0.1)
		for a in m.s.people:
			if a.working:
				var work=m.s.tasks.get(a.id,{}).get("type")
				if work in ["care","repair","shift","needs"]:
					if work!="care" or a.hp>0 and m.s.people[2].hp>=39:
						await shot(work,a.pos,6)
	assert("repair" in seen and "care" in seen)
	assert(not m.Response.command(m,"alert"))
	m.advance(3)
	await shot("alarm",Vector2i(-7,0),3)
	m.advance(27)
	await shot("shelter",Vector2i(-10,0))
	assert(not m.Response.command(m,"alert"))
	assert(not m.Inc.breach(m,"500"))
	m.advance(0.6)
	await shot("breach",Vector2i(2,0),5)
	base()
	assert(not m.Raid.launch(m))
	m.advance(4.5)
	await shot("raid",Vector2i.ZERO,2)
	for i in 180:
		m.advance(0.1)
		if m.s.people[0].shot>0:
			await shot("shot",m.s.people[0].pos,5)
			break
	base()
	assert(not m.install(Vector2i(-8,0),"lift"))
	assert(not m.install(Vector2i(-8,1),"lift"))
	assert(not m.install(Vector2i(-7,1),"office"))
	assert(not m.Roster.hire(m,"admin",0))
	var admin=m.s.people.back()
	for i in 260:
		m.advance(0.1)
		var c=m.s.lifts[Vector2i(-8,0)]
		if c.phase!="idle":
			await shot("lift-"+c.phase,Vector2i(-8,0),4)
		if admin.pos==admin.home: break
	assert("lift-run" in seen)
	if movie:
		movie.close()
	for routine in ["hunger","fatigue"]:
		base()
		var worker=m.s.people[1]
		worker[routine]=95.0
		for i in 200:
			m.advance(0.1)
			var pose=v.motion.poses[worker.id]
			if pose.act==(80 if routine=="hunger" else 86) and not pose.cycles:
				m.advance(0.5)
				await shot(routine,worker.pos,7)
				break
		assert(routine in seen)
	base()
	m.ops.Services.damage(m,Vector2i(-4,0),2)
	m.advance(1.1)
	assert(not m.s.rooms[Vector2i(-2,0)].powered)
	await shot("outage",Vector2i(-3,0),3.4)
	base()
	var npc=m.s.people[2]
	var look=v.Crew.region(npc.id,0)
	var snapshot=m.s.duplicate(true)
	game.inspect_person(npc.id)
	game.look_at_agent(true)
	assert(v.follow==npc.id and game.page=="")
	game.hide_ui()
	assert(v.no_hud and not game.hud.visible)
	game.hide_ui()
	game.overview()
	assert(v.follow==0 and game.hud.visible)
	for index in 3: game.set_quality(index)
	game.close()
	for index in v.LAYERS.size(): game.set_layer(index)
	assert(snapshot==m.s)
	m.restore(snapshot)
	assert(v.Crew.region(m.s.people[2].id,0)==look)
	for texture in v.Crew.SHEETS.values():
		assert(Rect2(Vector2.ZERO,texture.get_size()).encloses(v.Crew.region(3,139)))
	for speed in [1,2,3]:
		base()
		m.s.speed=speed
		for i in 120:
			m.advance(1.0/60)
			v.motion.sample(m)
			var a=m.s.people[2]
			var pose=v.motion.poses[a.id]
			var index=v.Crew.frame(pose,v.motion.clock,v.motion.alpha,a.id)
			assert(index>=0 and index<140)
		assert(is_equal_approx(m.s.time,2.0*speed))
	print("PASS visual integration ",seen.keys())
	quit()
