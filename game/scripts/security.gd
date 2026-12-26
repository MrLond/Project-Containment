extends RefCounted
const O=preload("res://data/operations.gd")

static func refuge(m,d,a,bunker=true):
	var best=m.NONE
	var dist=INF
	var options=d.facilities.get("shelter",[]) if bunker else m.cells
	for p in options:
		var r=m.s.rooms[p]
		if bunker:
			if d.used.get(p,0)>=m.capacity(r) or r.get("isolated",false) and p!=a.pos:
				continue
		elif r.kind in ["shelter","block","gate","entry"] or r.zone or r.broken:
			continue
		var cost=a.pos.distance_squared_to(p)
		if cost<dist and d.reachable(m,a.pos,p):
			best=p
			dist=cost
	if best==m.NONE and bunker:
		return refuge(m,d,a,false)
	if best!=m.NONE and bunker:
		d.reserve(best,m.capacity(m.s.rooms[best]))
	return best

static func plan(m,d):
	var s=m.s
	var evac=[]
	for a in d.civilians:
		var urgent=s.alert or a.pos.y in s.get("hot",{}) or a.home.y in s.get("hot",{}) or a.pos in d.unsafe or a.next in d.unsafe
		if a.role=="d":
			if urgent or m.s.rooms[a.home].broken or (a.get("returning",false) and not s.study):
				prisoner(m,d,a)
			continue
		if a.role in ["doctor","engineer"] and (s.get("core",false) or not s.alert) and a.pos not in d.unsafe and a.next not in d.unsafe:
			continue
		if urgent and not (s.get("core",false) and d.health(m,a)<4 and a.pos not in d.unsafe):
			evac.append(a)
	evac.sort_custom(func(a,b):return a.hp/d.maximum(m,a)<b.hp/d.maximum(m,b))
	for a in evac:
		if a.id in d.jobs:
			continue
		var p=refuge(m,d,a)
		var fallback=p==m.NONE or s.rooms[p].kind!="shelter"
		if p==m.NONE:
			p=a.pos
		if d.health(m,a)<=2 and p!=a.pos:
			var doc=d.pick(m,"doctor",a.pos)
			if doc==null:
				d.assign(a,"rescue",a.pos,"Ожидает спасателя",0,"Нет свободного врача")
				continue
			var together=doc.pos==a.pos and doc.next==a.next
			d.assign(doc,"rescue",p if together else a.pos,"Эвакуация пациента",a.id)
			if not together:
				p=a.pos
		d.assign(a,"evac",p,"Запасное укрытие" if fallback else "В бункер",0,"Нет доступного бункера" if fallback else "")

static func prisoner(m,d,a):
	var r=m.s.rooms[a.home]
	if d.arrived(a,a.home) and not r.broken and a.home not in d.unsafe:
		a.returning=false
		a.flee=false
		if d.health(m,a)==4 or m.s.alert:
			d.assign(a,"escort",a.home,"Изоляция в блоке D")
		return
	if d.health(m,a)<4 and not m.s.alert and a.pos not in d.unsafe:
		return
	var g=d.pick(m,"guard",a.pos)
	if g and not r.broken and d.reachable(m,a.pos,a.home):
		a.flee=false
		var met=g.pos==a.pos and g.next==a.next
		d.assign(g,"escort",a.home if met else a.pos,"Конвой №%d"%a.id,a.id)
		d.assign(a,"escort",a.home if met else a.pos,"Возврат с конвоем",g.id)
		return
	if not a.has("flee") or m.s.time>=a.get("decide",0):
		a.flee=m.rng.randf()<O.ESCAPE
		a.decide=m.s.time+10
	var p=Vector2i.ZERO if a.flee and d.reachable(m,a.pos,Vector2i.ZERO) else refuge(m,d,a,false)
	d.assign(a,"escort",a.pos if p==m.NONE else p,"Побег" if a.flee else "Ищет укрытие",0,"Нет конвоя")

static func loss(m,a,cause):
	var s=m.s
	if s.get("v2",false): m.ops.Medicine.loss(m,a)
	if s.study.get("carrying",false) and s.study.porter==a.id:
		s.study.parcel=a.pos
		s.study.porter=0
	if s.get("alpha",false):
		m.People.register(s,a,"Погиб • "+cause)
		for peer in s.people:
			if peer.get("bonds",{}).get(a.id,0)>2: peer.stress=minf(100,peer.stress+25)
	s.audit[cause]=s.audit.get(cause,0)+1
	if a.role=="d" and cause!="Эксперимент":
		s.violations+=1
		if s.get("alpha",false):
			s.ethics=mini(3,s.ethics+1)
			s.review=s.time+m.Rules.REVIEW
			m.ops.log_event(m,"EC • потери D • "+cause+" • пересмотр через 90 с")
		if s.get("v2",false): s.unrest=minf(100,s.get("unrest",0)+14)
	m.ops.log_event(m,"Погиб №%d • "%a.id+cause)

static func vitals(m,d):
	var remove=[]
	for a in m.s.people:
		if a.hp>0:
			if a.role=="d" and a.get("flee",false) and a.pos==Vector2i.ZERO and m.s.tasks.get(a.id,{}).get("label","")=="Побег":
				if "checkpoint" in m.s.get("surface",{}) and not a.get("stopped",false):
					a.stopped=true
					a.flee=false
					a.returning=true
					a.decide=m.s.time+12
					a.wait=12.0
					d.log_event(m,"КПП • попытка побега №%d"%a.id)
					d.dirty=true
					continue
				m.s.escapes+=1
				d.log_event(m,"Побег D-%d"%a.id)
				remove.append(a)
				continue
			if a.role=="d" and m.s.rooms[a.home].wear==3 and a.pos==a.home:
				d.Services.harm(m,a,1,"Условия содержания")
			if a.hp>0 and d.health(m,a)==1 and (m.s.tasks.get(a.id,{}).get("type","")!="patient" or not m.s.tasks[a.id].target):
				d.Services.harm(m,a,O.BLEED,"Без медицинской помощи")
		if a.hp<=0 and a.role=="d" and not a.has("ride"):
			if not a.get("dead",false):
				loss(m,a,a.get("cause","Прочее"))
				m.s.stats.deaths+=1
			remove.append(a)
	for a in remove:
		m.s.people.erase(a)
		d.dirty=true
	if remove:
		m.account()
