extends RefCounted
# Presentation snapshots, in atlas pixels. Updated at the end of each model
# step, even when several steps fall in a single render frame.
const Crew=preload("res://scripts/crew.gd")
var fallen=[]
var doors={}
var beds={}
var beds_used={}
const UNIT := Vector2(140,77)
const FEET := Vector2(0,26)
const STATIONS := [-48,-29,-10,10,29,48]
const WALK_STRIDE := 24.0
const RUN_STRIDE := 32.0

class Pose:
	var unit
	var act=0
	var hit=-1.0
	var shot_until=-1.0
	var turn=-1.0
	var health=0.0
	var limp=false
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
	var berth=-1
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
	var before := 0.0
	var door := 0.0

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
	fallen.clear()
	doors.clear()
	beds.clear()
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
	return m.lifts.shafts[p]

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
		return 42 if a.id%2 else -42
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
	if m.s.get("core",false):
		preferred=Crew.station(a,m.s.rooms[p],m.s.tasks.get(a.id,{}))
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
	pose.unit=a
	if a.hp<pose.health:
		pose.hit=m.s.time+0.22
	pose.health=a.hp
	pose.limp=a.role!="raid" and a.hp<m.ops.maximum(m,a)*0.65
	var old_dir=pose.direction
	var street=a.get("approach",0.0)>0
	var goal: Vector2
	if street:
		goal=Vector2(-a.approach*49,m.top_floor*UNIT.y-69)
	else:
		# Preserve both anchors over the edge, including a mid-edge change of goal.
		if pose.cell!=a.pos:
			pose.departure=pose.arrival if a.pos==pose.next else offset(m,a,pose,a.pos)
			pose.cell=a.pos
		if not a.has("ride") and a.pos.y==a.next.y and a.next!=a.pos and m.s.rooms[a.pos].kind=="lift":
			pose.departure=0
		if a.next!=pose.next:
			if a.next!=a.pos:
				pose.arrival=offset(m,a,pose,a.next)
			pose.next=a.next
		elif a.goal==a.next and m.s.rooms[a.next].kind!="lift" and not initial:
			# Reserve the same workstation while approaching or using it.
			if a.pos==a.next:
				var work=m.s.tasks.get(a.id,{})
				var wanted=pose.departure
				if m.s.get("core",false) and work and work.type not in ["wait","return","arrival"]:
					wanted=Crew.station(a,m.s.rooms[a.pos],work)
				pose.departure=assign(a.pos,wanted)
				pose.slot=pose.departure
			else:
				pose.arrival=assign(a.next,pose.arrival)
		goal=Vector2(a.pos).lerp(Vector2(a.next),a.progress)*UNIT+FEET
		var shift=lerpf(pose.departure,pose.arrival,a.progress)
		var j=m.s.tasks.get(a.id,{})
		if a.has("ride"):
			var car=m.s.lifts[shaft(m,a.pos)]
			shift=(2*a.ride-car.riders.size()+1)*minf(10,26.0/maxi(1,car.riders.size()-1))
		elif a.has("waiting"):
			var rank=a.waiting
			shift=(40+18*(int(rank/2.0)%2))*(1 if rank%2 else -1)
		elif j.has("slot"):
			shift=j.slot*a.facing
		elif a.pos==a.next and m.s.rooms[a.pos].kind=="lift":
			shift=42 if a.id%2 else -42
		goal.x+=shift
	var job=m.s.tasks.get(a.id,{})
	pose.act=Crew.activity(m,a,job) if a.pos==a.goal and a.pos==a.next and not street and not a.has("ride") else 0
	if pose.act==86:
		var dorm=m.s.rooms[a.pos].kind=="dorm"
		var count=3 if dorm else 2
		var capacity=6 if dorm else 4
		var mask=beds_used.get(a.pos,0)
		if pose.berth<0 or pose.berth>=capacity or mask & (1<<pose.berth):
			pose.berth=-1
			for i in capacity:
				if not mask & (1<<i):
					pose.berth=i
					break
		if pose.berth>=0:
			beds_used[a.pos]=mask | (1<<pose.berth)
			var dx=(-38+38*(pose.berth%count)) if dorm else (-29+58*(pose.berth%count))
			goal=Vector2(a.pos)*UNIT+FEET+Vector2(dx,-10-19*int(float(pose.berth)/count))
			beds[a.id]=dx
		else:
			pose.act=92
	elif pose.act==98 and job.get("target",0) in beds:
		var bed=beds[job.target]
		goal.x=a.pos.x*UNIT.x+bed+(15 if bed<0 else -15)
	else:
		pose.berth=-1
	pose.start=goal if initial else pose.end
	pose.phase=fposmod(pose.phase+pose.cycles,1.0)
	# Smooth a cancelled edge, entry via the checkpoint and changes of station.
	var limit=52.0 if a.role=="mtf" else 28.0
	if a.pos==a.next and not street and pose.start.y==goal.y:
		limit=8.0 if pose.act else 14.0
	if pose.start.y<FEET.y+m.top_floor*UNIT.y-1 and not street:
		limit=26.0
	pose.end=pose.start.move_toward(goal,limit)
	var dx=pose.end.x-pose.start.x
	var vertical=absf(pose.end.y-pose.start.y)>0.01
	var armed=a.role in ["guard","rapid","mtf","raid"]
	var emergency=m.s.alert or m.s.events or m.s.raiders
	pose.running=street or (emergency and (armed or a.goal==a.home)) or a.role=="mtf"
	pose.cycles=absf(pose.end.y-pose.start.y)/WALK_STRIDE if vertical and m.s.rooms[a.pos].kind=="stairs" else 0.0 if vertical else absf(dx)/(RUN_STRIDE if pose.running else WALK_STRIDE)
	pose.direction=int(signf(dx)) if pose.cycles>0 else a.facing
	var mode=0
	if a.shot>0: pose.shot_until=m.s.time+0.25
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
	if pose.act and not pose.cycles and not a.shot>0:
		pose.direction=1 if pose.departure<0 else -1
		if pose.act==98 and job.target in beds:
			pose.direction=-1 if beds[job.target]<0 else 1
		if job.get("type")=="project":
			pose.direction=-pose.direction
	if not pose.direction:
		pose.direction=old_dir
	if old_dir!=pose.direction and not initial:
		pose.turn=m.s.time
	if mode!=pose.mode or initial:
		pose.since=m.s.time-m.STEP
		if initial and mode==0:
			pose.since-=a.id%7*0.27
		pose.mode=mode
	if not street and a.pos!=a.next and a.pos.y==a.next.y:
		var edge=Vector2i(maxi(a.pos.x,a.next.x),a.pos.y)
		var gap=absf(pose.end.x-edge.x*UNIT.x+70)
		if gap<42: doors[edge]=m.s.time
		if m.s.rooms[a.next].kind=="gate" or m.s.rooms[a.pos].kind=="gate":
			doors[Vector3i((a.next if m.s.rooms[a.next].kind=="gate" else a.pos).x,a.pos.y,1)]=m.s.time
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
	beds_used.clear()
	beds.clear()
	while fallen and m.s.time-fallen[0].time>1.3:
		fallen.pop_front()
	for edge in doors.keys():
		if doors[edge]+0.45<m.s.time: doors.erase(edge)
	for key in cabins.keys():
		if key not in m.s.lifts:
			cabins.erase(key)
	for key in m.s.lifts:
		var state=m.s.lifts[key]
		var fresh=not cabins.has(key)
		if fresh:
			cabins[key]=Car.new()
		var c=cabins[key]
		c.start=state.y*UNIT.y if fresh else c.end
		c.end=state.y*UNIT.y
		c.before=state.door if fresh else c.door
		c.door=state.door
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
				var last=poses[id]
				if last.unit.hp<=0 and fallen.size()<24:
					fallen.append({"id":id,"pos":last.end,"role":last.unit.role,"time":m.s.time})
				poses.erase(id)
	rotor=fposmod(rotor+rotation,8.0)
	rotation=move_toward(rotation,2.0 if working else 0.0,0.5)
	if "018" in m.s.events:
		ball_sample(m,m.s.events["018"])
	else:
		ball_present=false
	sample(m)
