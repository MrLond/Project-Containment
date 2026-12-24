extends RefCounted
# Presentation snapshots, in atlas pixels. Updated at the end of each model
# step, even when several steps fall in a single render frame.
const UNIT := Vector2(140,77)
const FEET := Vector2(0,26)
const STATIONS := [-48,-29,-10,10,29,48]
const WALK_STRIDE := 24.0
const RUN_STRIDE := 32.0

class Pose:
	var start: Vector2
	var end: Vector2
	var phase := 0.0
	var cycles := 0.0
	var running := false
	var direction := 1
	var mode := 0
	var since := 0.0
	var seen := 0
	var slot := 0
	var stop := Vector2i(99,99)
	var cell := Vector2i(99,99)
	var next := Vector2i(99,99)
	var departure := 0
	var arrival := 0

	func at(weight: float) -> Vector2:
		return start.lerp(end,weight)

	func frame(weight: float, clock: float) -> int:
		var elapsed=maxf(0,clock-since)
		if cycles>0:
			var step=floori((phase+cycles*weight)*24.0+0.5)%24
			return (32 if running else 8)+step
		if mode==24 or mode==32:
			return 32+mode+int(elapsed*(7 if mode==24 else 5))%8
		if mode==40:
			return 72 if elapsed<0.10 else 73
		if mode==41:
			return 73
		return int(elapsed*3.5)%8

class Car:
	var start: float
	var end: float
	var target: float
	var rider := -1
	var chosen := -1
	var active := false

var poses := {}
var seats := {}
var cabins := {}
var tick_id := 0
var alpha := 0.0
var clock := 0.0
var rotor := 0.0
var rotation := 0.0
var ball_from := Vector2.ZERO
var ball_to := Vector2.ZERO
var ball_age := -1.0
var ball_present := false

func reset(m):
	poses.clear()
	cabins.clear()
	rotor=0.0
	rotation=0.0
	ball_present=false
	clock=m.s.time
	snapshot(m,true)

func sample(m):
	alpha=clampf(m.carry/m.STEP,0,1)
	clock=maxf(0,m.s.time-m.STEP+m.carry)

func shaft(m,p: Vector2i) -> Vector2i:
	while p+Vector2i.UP in m.s.rooms and m.s.rooms[p+Vector2i.UP].kind=="lift":
		p+=Vector2i.UP
	return p

func car(key: Vector2i) -> Car:
	if not cabins.has(key):
		var c=Car.new()
		c.start=key.y*UNIT.y
		c.end=c.start
		c.target=c.end
		cabins[key]=c
	return cabins[key]

func ride(m,a,pose: Pose):
	var key=shaft(m,a.pos)
	var c=car(key)
	# A shaft may be shared. Keep the current rider until their trip ends.
	if c.chosen<0 or c.rider==a.id:
		c.chosen=a.id
		c.target=pose.end.y-FEET.y
		c.active=true

func assign(p: Vector2i, preferred: int) -> int:
	var mask=seats.get(p,0)
	if mask==63:
		return preferred
	var best=-1
	var distance=1000
	for i in STATIONS.size():
		if mask & (1<<i):
			continue
		var gap=absi(STATIONS[i]-preferred)
		if gap<distance:
			best=i
			distance=gap
	seats[p]=mask | (1<<best)
	return STATIONS[best]

func offset(m,a,pose: Pose,p: Vector2i) -> int:
	if m.s.rooms[p].kind=="lift":
		return 0
	var normal=(a.id*17)%45-22
	if a.role in ["guard","d"] and m.s.tasks.get(a.id,{}).get("type","") in ["escort","test"]:
		normal=-14 if a.role=="guard" else 14
	if p!=a.goal:
		return normal
	var preferred=normal
	if a.role=="science":
		preferred=10 if p==a.home else -29
	elif a.role=="d" and p!=a.home:
		preferred=29
	if pose.stop==p:
		preferred=pose.slot
	pose.stop=p
	pose.slot=assign(p,preferred)
	return pose.slot

func track(m,a,initial=false) -> Pose:
	var pose: Pose=poses.get(a.id)
	if pose==null:
		pose=Pose.new()
		poses[a.id]=pose
		initial=true
	pose.seen=tick_id
	var street=a.get("approach",0.0)>0
	var goal: Vector2
	if street:
		goal=Vector2(-a.approach*49,m.top_floor*UNIT.y-69)
	else:
		# Preserve both anchors over the edge, including a mid-edge change of goal.
		if pose.cell!=a.pos:
			pose.departure=pose.arrival if a.pos==pose.next else offset(m,a,pose,a.pos)
			pose.cell=a.pos
		if a.next!=pose.next:
			if a.next!=a.pos:
				pose.arrival=offset(m,a,pose,a.next)
			pose.next=a.next
		elif a.goal==a.next and m.s.rooms[a.next].kind!="lift" and not initial:
			# Reserve the same workstation while approaching or using it.
			if a.pos==a.next:
				pose.departure=assign(a.pos,pose.departure)
				pose.slot=pose.departure
			else:
				pose.arrival=assign(a.next,pose.arrival)
		goal=Vector2(a.pos).lerp(Vector2(a.next),a.progress)*UNIT+FEET
		goal.x+=lerpf(pose.departure,pose.arrival,a.progress)
	pose.start=goal if initial else pose.end
	pose.phase=fposmod(pose.phase+pose.cycles,1.0)
	# Smooth a cancelled edge, entry via the checkpoint and changes of station.
	var limit=52.0 if a.role=="mtf" else 28.0
	if a.pos==a.next and not street and pose.start.y==goal.y:
		limit=14.0
	if pose.start.y<FEET.y+m.top_floor*UNIT.y-1 and not street:
		limit=26.0
	pose.end=pose.start.move_toward(goal,limit)
	var dx=pose.end.x-pose.start.x
	var vertical=absf(pose.end.y-pose.start.y)>0.01
	var armed=a.role in ["guard","mtf","raid"]
	var emergency=m.s.alert or m.s.events or m.s.raiders
	pose.running=street or (emergency and (armed or a.goal==a.home)) or a.role=="mtf"
	pose.cycles=0.0 if vertical else absf(dx)/(RUN_STRIDE if pose.running else WALK_STRIDE)
	pose.direction=int(signf(dx)) if pose.cycles>0 else a.facing
	var mode=0
	if a.shot>0 and pose.cycles==0:
		mode=40
		pose.direction=a.facing
	elif pose.cycles>0:
		mode=8
	elif not vertical and a.working:
		mode=32 if a.role=="science" else 24
		if a.role in ["science","d"]:
			pose.direction=1 if pose.slot<0 else -1
	elif armed and emergency:
		mode=41
	elif a.role=="science" and a.pos==a.home and a.pos==a.goal and a.wait>0 and pose.slot==10:
		pose.direction=1
		mode=24
	if mode!=pose.mode or initial:
		pose.since=m.s.time-m.STEP
		if initial and mode==0:
			pose.since-=a.id%7*0.27
		pose.mode=mode
	if not street and m.s.rooms[a.pos].kind=="lift":
		if vertical or a.pos.y!=a.next.y:
			ride(m,a,pose)
		elif a.next==a.pos:
			var c=car(shaft(m,a.pos))
			if not c.active:
				c.target=a.pos.y*UNIT.y
	elif not street and a.next!=a.pos and m.s.rooms[a.next].kind=="lift":
		var c=car(shaft(m,a.next))
		if not c.active:
			c.target=a.next.y*UNIT.y
	return pose

func get_pose(m,a) -> Pose:
	if not poses.has(a.id):
		return track(m,a,true)
	return poses[a.id]

func ball_sample(m,e):
	var pos=Vector2(e.pos)*UNIT
	if e.prev!=m.NONE:
		# Recover the flight duration at launch, then align to the actual next
		# bounce tick. In the capped-speed segment only the minimum applies.
		var elapsed=(1.1-0.02*e.age-e.delay)/0.98
		var duration=maxf(0.35,elapsed+e.delay)
		var steps=ceilf(duration/m.STEP-0.00001)*m.STEP
		pos=Vector2(e.prev).lerp(Vector2(e.pos),clampf((duration-e.delay)/steps,0,1))*UNIT
	ball_from=ball_to if ball_present and e.age>ball_age else pos
	ball_present=true
	ball_age=e.age
	ball_to=pos

func ball(m,e) -> Vector2:
	if not ball_present or e.age!=ball_age:
		ball_sample(m,e)
	var age=maxf(0,e.age-m.STEP*(1.0-alpha))
	var flight=fposmod(age*2.35,1.0)
	var bounce=Vector2(0,26-31*4*flight*(1-flight))
	return ball_from.lerp(ball_to,alpha)+Vector2(-5,-1).lerp(bounce,smoothstep(0,0.28,age))

func snapshot(m,initial=false):
	tick_id+=1
	seats.clear()
	for key in cabins.keys():
		if key not in m.s.rooms or m.s.rooms[key].kind!="lift" or shaft(m,key)!=key:
			cabins.erase(key)
			continue
		var c=cabins[key]
		c.active=false
		c.chosen=-1
		c.start=c.end
		var last=key
		while last+Vector2i.DOWN in m.s.rooms and m.s.rooms[last+Vector2i.DOWN].kind=="lift":
			last+=Vector2i.DOWN
		c.target=clampf(c.target,key.y*UNIT.y,last.y*UNIT.y)
	var working="914" in m.s.events
	var live=0
	for a in m.s.people:
		if a.hp>0:
			track(m,a,initial)
			live+=1
			if a.working and m.s.rooms[a.pos].scp=="914":
				working=true
	for a in m.s.raiders:
		track(m,a,initial)
		live+=1
	if live!=poses.size():
		for id in poses.keys():
			if poses[id].seen!=tick_id:
				poses.erase(id)
	for c in cabins.values():
		c.rider=c.chosen
		c.end=c.target if initial else move_toward(c.start,c.target,32.0 if c.active else 15.0)
		if initial:
			c.start=c.end
	rotor=fposmod(rotor+rotation,8.0)
	rotation=move_toward(rotation,2.0 if working else 0.0,0.5)
	if "018" in m.s.events:
		ball_sample(m,m.s.events["018"])
	else:
		ball_present=false
	sample(m)
