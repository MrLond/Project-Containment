extends SceneTree
const Sim=preload("res://scripts/sim.gd")
const View=preload("res://scripts/view.gd")
const Save=preload("res://scripts/save.gd")
const SLOT="res://../.tools/motion.bin"
var m
var v

func advance(delta):
	m.advance(delta)
	v.motion.sample(m)
	v.camera_frame(delta)

func foot(a):
	return v.motion.get_pose(m,a).at(v.motion.alpha)

func setup():
	m=Sim.new()
	m.rng.seed=444
	m.s.cash=80000.0
	assert(not m.build(Vector2i(-2,0),"control"))
	for x in range(2,7):
		assert(not m.build(Vector2i(x,0),"euclid" if x==2 else "euclid_hall"))
	assert(not m.acquire("018"))
	m.s.people[0].goal=Vector2i(6,0)
	v=View.new()
	v.sim=m
	v.size=Vector2(960,540)
	v.clamp_camera()

func stride(speed):
	setup()
	var a=m.s.people[0]
	m.s.speed=speed
	advance(0.1/speed)
	var x=foot(a).x
	var largest=0.0
	var indexes={}
	for i in floori(240.0/speed):
		advance(1.0/60)
		var dx=foot(a).x-x
		assert(dx>0 and dx<2.65*speed,"Discontinuity at %s dx %s"%[i,dx])
		largest=maxf(dx,largest)
		x+=dx
		var pose=v.motion.poses[a.id]
		assert(absf(pose.cycles*v.motion.WALK_STRIDE-absf(pose.end.x-pose.start.x))<0.001)
		indexes[pose.frame(v.motion.alpha,v.motion.clock)]=true
	assert(indexes.size()>=8)
	print("x",speed," max atlas px/frame ",largest," sampled poses ",indexes.size())
	v.free()

func rates(fps):
	setup()
	for speed in [1,2,0,3,1]:
		m.s.speed=speed
		for i in fps:
			advance(1.0/fps)
	assert(is_equal_approx(m.s.time,7.0))
	var result=m.s.duplicate(true)
	v.free()
	return result

func transitions():
	setup()
	var a=m.s.people[0]
	advance(1.35)
	var x=foot(a)
	var t=v.motion.clock
	m.s.speed=0
	advance(2.0)
	assert(x==foot(a) and t==v.motion.clock)
	assert(not m.build(Vector2i(-3,0),"post"))
	assert(x==foot(a))
	m.s.speed=3
	advance(1.0/60)
	assert(foot(a).x>x.x and foot(a).x-x.x<8)
	m.s.speed=1
	a.goal=a.home
	for i in 110:
		var before=foot(a)
		advance(1.0/60)
		assert(foot(a).distance_to(before)<3.0)
	a.goal=Vector2i(6,0)
	for i in 60:
		if a.next==Vector2i(2,0) and a.progress>0.25:
			break
		advance(0.1)
	assert(a.next==Vector2i(2,0))
	var gate=Vector2i(1,0)
	var zone=m.s.rooms[Vector2i(2,0)].zone
	assert(v.shutter_fraction(gate)==0)
	assert(not m.Response.command(m,"lock",zone))
	assert(v.shutter_fraction(gate)==0)
	for i in 12:
		var before=foot(a)
		advance(1.0/60)
		assert(foot(a).distance_to(before)<5)
	var half=v.shutter_fraction(gate)
	assert(half>0.45 and half<0.6)
	m.s.speed=0
	advance(0.5)
	assert(v.shutter_fraction(gate)==half)
	assert(not m.Response.command(m,"lock",zone))
	assert(v.shutter_fraction(gate)==half)
	m.s.speed=1
	advance(0.4)
	assert(v.shutter_fraction(gate)==0)
	assert(not m.Inc.breach(m,"018"))
	var e=m.s.events["018"]
	var prev=v.motion.ball(m,e)
	for i in 140:
		advance(1.0/60)
		var ball=v.motion.ball(m,e)
		assert(ball.distance_to(prev)<6.5)
		prev=ball
	assert(Save.write(m.s,SLOT))
	var loaded=Save.restore(SLOT)
	assert(loaded==m.s)
	advance(2.7)
	m.restore(loaded)
	var pose=v.motion.poses[m.s.people[0].id]
	assert(pose.start==pose.end and v.motion.alpha==0)
	assert(v.motion.ball_from==v.motion.ball_to)
	var mouse=Vector2(340,120)
	var fixed=v.to_world(mouse)
	v.scale_at(mouse,1.6)
	var old=v.lens
	for i in 60:
		v.camera_frame(1.0/60)
		assert(v.lens>=old and v.lens<=v.zoom)
		assert(v.to_world(mouse).distance_to(fixed)<0.005)
		old=v.lens
	assert(not v.travelling)
	assert(not m.build(Vector2i(7,0),"euclid"))
	assert(not m.acquire("012"))
	assert(not m.Raid.launch(m))
	var enemy=m.s.raiders[0]
	var start=foot(enemy)
	for i in 30:
		advance(1.0/60)
		var now=foot(enemy)
		assert(now.x>=start.x and now.x-start.x<1)
		start=now
		var gait=v.motion.poses[enemy.id]
		assert(gait.running)
		assert(absf(gait.cycles*v.motion.RUN_STRIDE-absf(gait.end.x-gait.start.x))<0.001)
	v.focus_at(Vector2i(-3,0))
	assert(v.eye!=v.center)
	for i in 60:
		v.camera_frame(1.0/60)
	assert(v.eye==v.center)
	v.free()

func lift():
	setup()
	var a=m.s.people[0]
	var top=Vector2i(-3,0)
	assert(not m.build(top,"lift"))
	assert(not m.build(top+Vector2i.DOWN,"lift"))
	a.goal=top+Vector2i.DOWN
	var samples=0
	for i in 420:
		advance(1.0/60)
		var y=foot(a).y-26
		if y>0 and y<77:
			var c=v.motion.cabins[top]
			assert(absf(lerpf(c.start,c.end,v.motion.alpha)-y)<0.001)
			assert(v.motion.poses[a.id].cycles==0)
			samples+=1
	assert(samples>50)
	v.free()

func _initialize():
	for speed in [1,2,3]:
		stride(speed)
	var ref=rates(60)
	for fps in [12,24,30,90,120]:
		assert(rates(fps)==ref)
	transitions()
	lift()
	print("PASS motion / speed, cadence, pause, routing, gate, breach, save, camera, lift")
	quit()
