extends RefCounted
const EXTERNAL=95
const PICKUP=25
const SUPPORT=75
const TRIAGE=0.75

static func state(m,a):
	var h=m.ops.health(m,a)
	if h==3 and a.hp<=TRIAGE*m.ops.maximum(m,a): return "Среднее ранение"
	return m.ops.O.HEALTH[h]

static func loss(m,a):
	var s=m.s
	if not s.has("bodies"): s.bodies={}
	s.bodies[a.id]={"pos":a.pos,"role":a.role,"carrier":0,"due":s.time+EXTERNAL,"stored":false}
	for b in s.people:
		if not b.temp and b.hp>0 and b.pos==a.pos:
			b.stress=minf(100,b.stress+18)

static func plan(m,d):
	var s=m.s
	var bodies=s.get("bodies",{})
	for id in bodies.keys():
		var body=bodies[id]
		if s.time>=body.due and not s.raiders:
			bodies.erase(id)
			d.log_event(m,"Вывоз • №%d"%id)
		elif body.stored:
			d.reserve(body.pos,9999)
	if s.alert: return
	for id in bodies:
		var b=bodies[id]
		if b.stored: continue
		var worker=d.people.get(b.carrier)
		if worker and worker.id in d.jobs:
			b.carrier=0
			worker=null
		if worker==null: worker=d.pick(m,"service",b.pos)
		if not worker: continue
		for p in d.facilities.get("morgue",[]):
			if not d.reachable(m,b.pos,p) or not d.reserve(p,m.capacity(s.rooms[p])): continue
			if d.arrived(worker,b.pos): b.carrier=worker.id
			d.assign(worker,"transfer",p if b.carrier else b.pos,"В морг" if b.carrier else "Забрать погибшего",id)
			break
	for a in d.civilians:
		if a.stress<SUPPORT or a.role in ["d","doctor"] or a.id in d.jobs or a.get("approach",0)>0: continue
		for p in d.facilities.get("clinic",[]):
			var doc=d.pick(m,"doctor",p)
			if doc and d.reachable(m,a.pos,p) and d.reserve(p,m.capacity(s.rooms[p])):
				d.assign(doc,"support",p,"Консультация",a.id)
				d.assign(a,"support",p,"Помощь при стрессе",doc.id)
				break

static func tick(m,d):
	for id in m.s.get("bodies",{}):
		var b=m.s.bodies[id]
		if not b.carrier: continue
		var a=d.people.get(b.carrier)
		var task=m.s.tasks.get(b.carrier,{})
		if not a or task.get("type")!="transfer" or task.target!=id:
			b.carrier=0
			continue
		b.pos=a.pos
		if d.arrived(a,task.place) and m.s.rooms[a.pos].kind=="morgue":
			b.stored=true
			b.due=m.s.time+PICKUP
			b.carrier=0
			d.log_event(m,"Морг • принят №%d"%id)
			d.dirty=true
