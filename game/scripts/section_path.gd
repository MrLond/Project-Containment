extends RefCounted

# Per-actor staging only. The grid and task clocks always belong to Sim.
const FRONT=0.22
const INSIDE=-1.52
const SILL=-2.62
const FOOT=26.0/17.5
var point: Vector3
var initial=true
var gait=0.0
var gait_speed=0.0
var heading=1
var turning=0.0
var at_door=null
var on_stairs=false
var rest=0.0
var held=false

static func flight(u:float)->Vector2:
	# Approach on the landing, follow the treads, leave on the next landing.
	var rise=clampf((u-0.18)/0.64,0,1)
	var access=smoothstep(0,0.18,u)*smoothstep(0,0.18,1-u)
	return Vector2((rise*2-1)*3.16*access,rise)

func project(a,pose,at,s,dt):
	var old=point
	var room=s.rooms[a.pos]
	var lift=a.has("ride")
	var goal=Vector3(at.x,-at.y,FRONT)
	var stair=room.kind=="stairs" and not lift and (a.next.y!=a.pos.y or absf(pose.start.y-pose.end.y)>0.001)
	on_stairs=stair
	var task=s.tasks.get(a.id,{})
	var inside=a.next==a.pos and task.get("place")==a.pos and not lift and a.get("approach",0)<=0 and room.kind not in ["stairs","lift","hall","gate"]
	var work=inside and a.get("depth",1.0)>=0.99
	var berth=pose.act==86 and work
	at_door=null
	if stair:
		var step=(goal.y+FOOT)/4.4
		var base=floorf(step)
		var u=step-base
		var offset=flight(u)
		goal.x+=offset.x
		goal.y=base*4.4+offset.y*4.4-FOOT
	elif lift:
		goal.z=-0.68
	elif work:
		goal.z=INSIDE
		if berth:
			var beds=room.kind=="dorm"
			var row=pose.berth%2
			goal.x=a.pos.x*8+(-0.28 if row==0 else 2.06)
			goal.y=-a.pos.y*4.4-FOOT+0.78+(1.30 if beds and pose.berth>=2 else 0.0)
			goal.z=-1.72
		elif pose.act and not task.get("convoy",false):
			goal.x=maxf(a.pos.x*8-0.96,goal.x)
	elif inside:
		goal.x=a.pos.x*8+SILL
	if initial:
		point=goal
		initial=false
		heading=pose.direction
	elif dt>0:
		# Walk to the door on the correct side before crossing the threshold.
		var passing=not lift and not stair and absf(point.z-goal.z)>0.04 and (goal.z>=0 and point.z<-0.75 or goal.z<=INSIDE and point.z>INSIDE+0.04)
		var waypoint=goal
		if passing:
			var origin=a.pos if goal.z<0 else Vector2i(roundi(point.x/8.0),roundi(-(point.y+FOOT)/4.4))
			var sill=origin.x*8+SILL
			waypoint=Vector3(sill,-origin.y*4.4-FOOT,point.z)
			if absf(point.x-sill)<0.04:
				waypoint.z=goal.z
			at_door=origin
		var distance=point.distance_to(waypoint)
		var speed=13.0 if stair or lift else 10.0 if passing else 14.0 if pose.running else 9.0
		point=point.move_toward(waypoint,dt*maxf(speed,distance*3))
		if not lift:
			var stride=Vector2(point.x-old.x,point.z-old.z).length()
			gait_speed=stride/dt
			gait=fposmod(gait+stride/(1.85 if pose.running else 1.43),1.0)
		else: gait_speed=0
		var face=signi(roundi((point.x-old.x)*10000)) if absf(point.x-old.x)>0.001 else pose.direction
		if face and face!=heading:
			turning=0.12
			heading=face
		turning=maxf(0,turning-dt)
	rest=move_toward(rest,1 if berth and point.distance_to(goal)<0.3 else 0,dt*4)
	held=s.study.get("carrying",false) and s.study.get("porter")==a.id
	if s.get("shipments",{}):
		for job in s.shipments.values():
			if job.porter==a.id: held=true
