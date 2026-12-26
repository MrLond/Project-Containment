extends RefCounted
const K=preload("res://data/core.gd")

static func reason(m,p):
	var r=m.s.rooms[p]
	var id=r.scp
	if r.broken:
		return "Отказ оборудования"
	if m.s.get("v2",false) and not m.Foundation.suitable(m,r,id):
		return "Нарушены требования проекта • "+K.SUPPLY[id][4]
	if K.SUPPLY[id][3] and not r.powered:
		return "Нет питания • "+K.SUPPLY[id][4]
	if r.wear and r.level==1:
		return "Повреждение • "+K.SUPPLY[id][4]
	if id=="914" and (m.counts.guard<2 or m.s.time-r.get("staffed",r.get("fed",0))>18):
		return "Нужны два сотрудника СБ"
	if id=="871":
		if m.s.time-r.get("fed",0)>m.DAY:
			return "Пропущен суточный протокол D"
		if not m.s.get("coverage",{}).has(p.y):
			return "Нет видеонаблюдения на этаже"
	return ""

static func check(m):
	var s=m.s
	s.coverage={}
	s.response=false
	for p in m.cells:
		var r=s.rooms[p]
		if r.get("powered",true) and (r.kind=="monitor" or s.get("v2",false) and r.kind in ["checkpoint","control"]):
			s.coverage[p.y]=true
		if r.get("powered",true) and (r.kind=="response" or s.get("v2",false) and r.kind=="barracks"):
			s.response=true
	for p in m.chambers:
		var r=s.rooms[p]
		if not r.scp or r.scp in s.stolen or s.get("shipments",{}).get(r.scp,{}).get("loaded",false):
			continue
		var why=reason(m,p)
		if why!=r.get("fault",""):
			m.ops.log_event(m,"SCP-"+r.scp+" • "+(why if why else "Условия восстановлены"))
			m.ops.dirty=true
		r.fault=why
		if not why or r.scp in s.events:
			r.exposure=0
			continue
		r.exposure=r.get("exposure",0)+1
		var grace=K.GRACE[r.scp]*r.level+8*int("checks" in s.get("projects_done",{}))+int(s.time-r.get("inspected",-100)<30)*5
		if r.exposure>=grace:
			m.Inc.breach(m,r.scp,why)
			r.exposure=0

static func detect(m):
	var s=m.s
	var hot={}
	for e in s.events.values():
		if not e.get("detected",false):
			var seen=s.get("coverage",{}).has(e.pos.y) or e.age>=4
			if not seen:
				for a in s.people:
					if a.hp>0 and not a.has("ride") and a.pos.y==e.pos.y and absi(a.pos.x-e.pos.x)<=1:
						seen=true
						break
			if not seen:
				continue
			e.detected=true
			if s.speed>1:
				s.speed=1
			m.Inc.log_event(m,"Локальная тревога • SCP-"+e.id+" • "+e.cause)
		hot[e.pos.y]=true
		hot[e.home.y]=true
		for p in e.spread:
			hot[p.y]=true
	for enemy in s.raiders:
		hot[enemy.pos.y]=true
	if hot!=s.hot:
		if not hot:
			m.ops.log_event(m,"Локальная тревога снята")
		s.hot=hot
		m.ops.dirty=true

static func daily(m,d):
	var p=m.locate("871")
	if p==m.NONE or m.s.alert or "871" in m.s.events or m.blocked(p) or p in d.unsafe:
		return
	var room=m.s.rooms[p]
	if m.s.time-room.get("fed",0)<25:
		return
	var a=d.pick(m,"d",p)
	if a:
		d.assign(a,"feeding",p,"Суточный протокол SCP-871")

static func watch(m,d):
	var p=m.locate("914")
	if p==m.NONE or m.s.alert or m.s.events or m.s.raiders or m.blocked(p):
		return
	var present=0
	for a in d.free.get("guard",[]):
		if d.arrived(a,p) and a.hp>0:
			present+=1
	if present>=2:
		m.s.rooms[p].staffed=m.s.time
	var escort=1 if m.s.study and m.s.study.id=="914" else 0
	if m.s.get("v2",false) and escort:
		var guard=d.people.get(m.s.study.guard)
		if not guard or not d.arrived(guard,p): escort=0
	for i in 2-escort:
		var a=d.pick(m,"guard",p)
		if a:
			d.assign(a,"shift",p,"Охрана SCP-914")
