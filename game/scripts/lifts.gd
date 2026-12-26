extends RefCounted

const O=preload("res://data/operations.gd")
const LABELS={"idle":"Стоит","fetch":"На вызов","open":"Открытие","exit":"Высадка","board":"Посадка","close":"Закрытие","run":"В пути"}
var shafts={}
# Calls are renewed by travel each step. Only ids and trip data enter the save.
var calls={}

func rebuild(m):
	var old=m.s.get("lifts",{})
	if not m.s.has("lifts"):
		# Legacy vertical walks have no shared cabin. Reissue from last landing.
		for a in m.s.people+m.s.raiders:
			if a.pos.y!=a.next.y:
				a.next=a.pos
				a.progress=0.0
		if m.s.get("study",{}):
			var t=m.s.study
			if t.stage==1:
				t.stage=0
	calls.clear()
	shafts.clear()
	var cars={}
	for p in m.cells:
		if m.s.rooms[p].kind!="lift" or m.s.rooms.get(p+Vector2i.UP,{}).get("kind")=="lift":
			continue
		var q=p
		var car=null
		while m.s.rooms.get(q,{}).get("kind")=="lift":
			shafts[q]=p
			if q in old and car==null:
				car=old[q]
			q+=Vector2i.DOWN
		if car==null:
			car={"y":float(p.y),"to":p.y,"phase":"idle","time":0.0,"door":0.0,"queue":[],"riders":[]}
		car.y=clampf(car.y,p.y,q.y-1)
		cars[p]=car
	m.s.lifts=cars

func busy(m,p):
	var c=m.s.lifts[shafts[p]]
	return c.phase!="idle" or not c.queue.is_empty()

func call_car(m,a,q,safe):
	var key=shafts[a.pos]
	var c=m.s.lifts[key]
	while q!=a.goal:
		var n=m.step(q,a.goal,a.role=="mtf",safe)
		if n==m.NONE or n.x!=q.x or n==q:
			break
		q=n
	if a.id not in c.queue:
		c.queue.append(a.id)
	calls[a.id]=[a,q,key]
	a.waiting=0

func phase(c,name):
	c.phase=name
	c.time=0.0

func board(m,c,first):
	var origin=first[0].pos
	var group=m.s.tasks.get(first[0].id,{}).get("convoy",false)
	c.to=first[1].y
	var capacity=m.capacity(m.s.rooms[origin])
	for uid in c.queue.duplicate():
		var entry=calls[uid]
		var a=entry[0]
		if a.pos!=origin or entry[1].y!=c.to or group!=m.s.tasks.get(uid,{}).get("convoy",false):
			continue
		c.queue.erase(uid)
		c.riders.append(uid)
		a.erase("waiting")
		a.ride=c.riders.size()-1
		a.next=entry[1]
		a.progress=0.0
		if c.riders.size()>=capacity:
			break
	if group:
		# Line up in the order in which the escort leaves the cabin.
		var landing=first[1]
		var step=m.step(landing,first[0].goal,false,true)
		var direction=signi(step.x-landing.x) if step!=m.NONE else 0
		if direction:
			c.riders.sort_custom(func(left,right):
				return m.s.tasks[left].slot*direction<m.s.tasks[right].slot*direction)
			for index in c.riders.size():
				var person=calls[c.riders[index]][0]
				person.ride=index
				person.facing=direction
	phase(c,"board")

func update(m,c,level=1):
	c.time+=m.STEP
	match c.phase:
		"idle":
			if c.queue:
				c.to=calls[c.queue[0]][0].pos.y
				phase(c,"open" if c.y==c.to else "fetch")
		"fetch","run":
			c.y=move_toward(c.y,c.to,O.LIFT_SPEED*m.STEP*(1+0.25*(level-1)))
			if c.y==c.to:
				phase(c,"open")
		"open":
			c.door=move_toward(c.door,1.0,m.STEP/O.DOOR_TIME)
			if c.door>=1:
				phase(c,"exit")
				if not c.riders:
					c.time=O.EXIT_TIME
		"exit":
			if c.time+0.00001>=O.EXIT_TIME:
				if c.queue and calls[c.queue[0]][0].pos.y==c.y:
					board(m,c,calls[c.queue[0]])
				else:
					phase(c,"close")
		"board":
			if c.time+0.00001>=O.BOARD_TIME:
				phase(c,"close")
		"close":
			c.door=move_toward(c.door,0.0,m.STEP/O.DOOR_TIME)
			if c.door<0.00001:
				c.door=0.0
				phase(c,"run" if c.riders else "idle")

func tick(m):
	if not m.s.lifts:
		return
	for key in m.s.lifts:
		var c=m.s.lifts[key]
		for i in range(c.queue.size()-1,-1,-1):
			var uid=c.queue[i]
			if uid not in calls or calls[uid][2]!=key or calls[uid][0].hp<=0:
				c.queue.remove_at(i)
		if m.s.get("v2",false) and not m.s.rooms[key].get("powered",true):
			c.queue.clear()
			if c.phase=="fetch" and not c.riders:
				c.to=roundi(c.y)
		if not m.s.get("v2",false) or m.Access.electronic(m.s.rooms[key]) or not c.riders:
			update(m,c,m.s.rooms[key].level)
		if c.queue:
			var ranks={}
			for uid in c.queue:
				var a=calls[uid][0]
				a.waiting=ranks.get(a.pos,0)
				ranks[a.pos]=a.waiting+1
	for list in [m.s.people,m.s.raiders]:
		for a in list:
			if a.has("waiting") and a.id not in calls:
				a.erase("waiting")
			if not a.has("ride"):
				continue
			var c=m.s.lifts[shafts[a.pos]]
			if c.phase=="exit":
				a.pos=a.next
				if m.s.get("study",{}).get("porter")==a.id:
					m.s.study.parcel=a.pos
				a.progress=0.0
				a.erase("ride")
			else:
				a.progress=(c.y-a.pos.y)/(a.next.y-a.pos.y)
	for c in m.s.lifts.values():
		if c.phase=="exit":
			c.riders.clear()
	calls.clear()
