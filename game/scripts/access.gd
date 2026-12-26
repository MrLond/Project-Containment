extends RefCounted
const O=preload("res://data/operations.gd")
const ORDER=["admin","dorm","shop","lab","clinic","post","contain","block"]
const RESERVE=30.0
const OPEN=0.3
const NAMES=["Standard Door","Security Door","Blast Door","Containment Door"]

static func category(m,r):
	if r.kind in m.C.CLASSES or r.kind=="vault": return "contain"
	return O.TYPES.get(r.kind,"admin")

static func sectors(m):
	var seen={}
	var locks={}
	for origin in m.cells:
		var r=m.s.rooms[origin]
		r.merge({"battery":RESERVE,"door":0.0,"strength":1,"access":1 if r.kind in ["lab","control","vault","post"] or r.kind in m.C.CLASSES else 0})
		if r.kind=="gate":
			r.zone=0
			r.dept="post"
			continue
		if origin in seen: continue
		var zone=r.id
		var rank=0
		var group=[origin]
		var bounded=false
		var locked=false
		seen[origin]=true
		var i=0
		while i<group.size():
			var p=group[i]
			i+=1
			var room=m.s.rooms[p]
			zone=mini(zone,room.id)
			locked=locked or room.zone in m.s.locked
			var weight=ORDER.find(category(m,room))
			rank=maxi(rank,weight)
			for q in m.links[p]:
				if m.s.rooms[q].kind=="gate":
					bounded=true
				elif q not in seen:
					group.append(q)
					seen[q]=true
		var internal=bounded and Vector2i.ZERO not in group
		if rank==7 and not internal:
			rank=0
			for q in group:
				var weight=ORDER.find(category(m,m.s.rooms[q]))
				if weight!=7: rank=maxi(rank,weight)
		if locked and internal: locks[zone]=true
		for q in group:
			m.s.rooms[q].zone=zone if internal else 0
			m.s.rooms[q].dept=ORDER[rank]
	m.s.locked=locks

static func type_of(m,r):
	if r.kind in m.C.CLASSES or r.kind=="vault": return NAMES[3]
	return NAMES[2] if r.kind=="gate" or r.strength>=3 else NAMES[1] if r.strength>1 or r.access else NAMES[0]

static func electronic(r):
	return r.get("powered",true) or r.get("battery",RESERVE)>0

static func permission(m,a,p,task):
	var r=m.s.rooms[p]
	if m.s.get("alpha",false):
		var job=m.s.tasks.get(a.id,{})
		if job.get("place")!=p or job.get("type")!=task or m.blocked(p) and a.pos!=p: return false
		if task=="exit": return p==Vector2i.ZERO
		if task=="shift" and a.role=="service": return not r.scp and r.kind not in ["armory","archive","block"]
		if task in ["test","delivery","escort","care","repair","project","rescue","patient","evac","feeding","detain"]: return true
		if r.scp and task=="shift":
			var index=0 if a.role=="keeper" else 1
			return a.role in ["keeper","guard"] and a.clearance>=m.Rules.RIGHTS[r.scp][index]
		if r.kind=="archive" and a.role not in ["isd","raisa"]: return false
	if task in ["detain","repair","project","care","rescue","patient","evac","escort","feeding"]: return true
	if a.role=="d" and task=="test": return true
	return a.get("clearance",0)>=r.access and (electronic(r) or r.kind not in m.C.CLASSES+["vault","gate"])

static func tick(m):
	var route_change=false
	for r in m.s.rooms.values():
		var on=electronic(r)
		r.battery=clampf(r.battery+(2 if r.get("powered",true) else -1)*m.STEP,0,RESERVE*r.level*(2 if "relay" in m.s.get("projects_done",{}) else 1))
		if on!=electronic(r) and r.kind=="gate": route_change=true
		r.door=move_toward(r.door,1.0 if r.get("open_until",0)>m.s.time else 0.0,m.STEP/OPEN)
	if route_change: m.routes.clear()
	for a in m.s.people:
		if a.hp<=0: continue
		var task=m.s.tasks.get(a.id,{})
		var room=m.s.rooms[a.pos]
		var enter=task.get("place") == a.pos and a.pos==a.next and not a.has("ride") and a.get("approach",0)<=0 and permission(m,a,a.pos,task.type)
		if enter or a.get("depth",0)>0:
			room.open_until=m.s.time+0.55
			if room.door>=0.99:
				a.depth=move_toward(a.get("depth",0),1.0 if enter else 0.0,m.STEP/0.35)
		if a.next!=a.pos and m.s.rooms[a.next].kind=="gate":
			m.s.rooms[a.next].open_until=m.s.time+0.55
