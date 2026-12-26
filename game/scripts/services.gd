extends RefCounted
const O=preload("res://data/operations.gd")

static func damage(m,p,amount=1,impact="wear"):
	var r=m.s.rooms[p]
	if m.s.get("v2",false) and impact!="wear":
		if impact in r.get("shields",[]): return
		if impact=="physical":
			var cap=m.Planning.CAP[r.strength-1]
			r.structure=maxi(0,r.get("structure",cap)-amount*50)
			if r.structure>0: return
			amount=2
	var before=r.wear
	r.wear=mini(3,r.wear+amount)
	r.broken=r.wear>=2
	if before<2 and r.broken:
		m.ops.log_event(m,"Отказ • №%d "%r.id+m.C.ROOMS[r.kind][0])
		var access_changed=not m.s.locked.is_empty() and r.kind=="gate" or r.get("isolated",false)
		if r.kind=="gate":
			for q in m.links[p]:
				m.s.locked.erase(m.s.rooms[q].zone)
		if r.kind=="shelter":
			r.isolated=false
		m.rebuild(access_changed)
		m.account()
	m.ops.dirty=true

static func harm(m,a,value,cause):
	if a.hp<=0:
		return
	var h=m.ops.health(m,a)
	a.hp-=value
	a.cause=cause
	if m.s.get("alpha",false) and not a.temp and h!=m.ops.health(m,a): m.People.register(m.s,a,cause)
	if m.ops.health(m,a)!=h:
		m.ops.dirty=true
		if a.hp>0:
			m.ops.log_event(m,"Ранение №%d • "%a.id+O.HEALTH[m.ops.health(m,a)])

static func patients(m,d):
	var injured=d.injured
	injured.sort_custom(func(a,b): return a.hp/d.maximum(m,a)<b.hp/d.maximum(m,b))
	for a in injured:
		if a.id in d.jobs:
			continue
		if m.s.alert and not m.s.get("core",false) and a.role not in ["guard","mtf"]:
			continue
		var h=d.health(m,a)
		var bed=m.NONE
		var dist=INF
		var options=d.facilities.get("clinic",[])+d.facilities.get("ward",[])+(d.facilities.get("quarantine",[]) if a.get("cause","")=="Нарушение содержания" else [])
		var preferred="quarantine" if a.get("cause","")=="Нарушение содержания" else "ward" if h==3 else "clinic"
		for p in options:
			if d.used.get(p,0)>=m.capacity(m.s.rooms[p]) or (m.s.alert and not m.s.get("core",false)):
				continue
			var cost=p.distance_squared_to(a.pos)+(2000 if m.s.get("v2",false) and m.s.rooms[p].kind!=preferred else 0)
			if cost<dist and d.reachable(m,a.pos,p):
				bed=p
				dist=cost
		if bed==m.NONE:
			if h<=2 or a.role not in ["guard","rapid","mtf","engineer","doctor"]:
				d.assign(a,"wait",a.pos,"Ждёт помощи",0,"Нет доступной койки")
			continue
		d.reserve(bed,m.capacity(m.s.rooms[bed]))
		var doctor=d.pick(m,"doctor",a.pos if h<=2 else bed)
		var moving=h<=2 and not d.arrived(a,bed)
		var ready=doctor!=null and d.arrived(doctor,a.pos)
		if moving and ready:
			a.carrier=doctor.id
		if moving and doctor!=null and a.get("carrier",-1)==doctor.id and doctor.pos==a.pos:
			ready=true
		d.assign(a,"patient",bed if not moving or ready else a.pos,"В медпункт" if not moving or ready else "Ожидает врача",doctor.id if doctor else 0,"Очередь к врачу" if not doctor else "")
		if doctor:
			d.assign(doctor,"care",a.pos if moving and not ready else bed,"Эвакуация раненого" if moving else "Лечение",a.id)

static func wear(m):
	# Only one overdue unit per inspection. A serviced unit starts a new cycle.
	var oldest=m.NONE
	var age=O.SERVICE*2.0
	for p in m.cells:
		var r=m.s.rooms[p]
		if r.kind in ["entry","hall","lift"] or r.broken:
			continue
		if m.s.time-r.service>age:
			age=m.s.time-r.service
			oldest=p
	if oldest!=m.NONE:
		damage(m,oldest)
		m.s.rooms[oldest].service=m.s.time

static func repairs(m,d):
	if not d.free.has("engineer"):
		return
	var todo=[[],[],[],[]]
	for p in m.cells:
		var r=m.s.rooms[p]
		if p in d.unsafe or m.blocked(p) or d.used.has("study"+str(p)):
			continue
		if r.wear or r.broken:
			todo[0 if r.scp or r.kind in ["generator","backup"] else 1 if r.kind in ["gate","post","control","shelter"] else 2].append(p)
		elif m.s.time-r.service>=O.SERVICE and (not m.s.study or p not in [m.s.study.gear,m.s.study.site,m.s.study.lab]):
			todo[3].append(p)
	for i in todo.size():
		for p in todo[i]:
			var a=d.pick(m,"engineer",p)
			if a and (not m.s.alert or m.s.get("core",false) and i<3) and (not m.s.rooms[a.home].broken or p==a.home):
				d.assign(a,"repair",p,"Ремонт" if i<3 else "Обслуживание",m.s.rooms[p].id)

static func perform(m,d,a,j):
	if j.type=="support" and j.target in d.people and d.arrived(d.people[j.target],a.pos):
		a.working=true
		if a.role!="doctor": a.stress=maxf(0,a.stress-10*m.STEP)
	if j.type=="care" and d.people.has(j.target):
		if m.s.get("v2",false) and d.health(m,d.people[j.target])==1 and d.arrived(d.people[j.target],a.pos):
			if m.Logistics.use(m,"medical",m.STEP,j):
				a.working=true
				d.people[j.target].hp+=O.HEAL*m.STEP
			return
		var b=d.people[j.target]
		if b.hp>0 and d.arrived(b,a.pos) and m.s.rooms[a.pos].kind in ["clinic","ward","quarantine"] and not m.s.rooms[a.pos].broken:
			a.working=true
			if not m.Logistics.use(m,"medical",m.STEP,j): return
			b.hp=minf(d.maximum(m,b),b.hp+O.HEAL*m.STEP*(1+m.Rules.TRAIT_GAIN*int("Эмпатия" in a.get("traits",[]))))
			if d.health(m,b)==4:
				b.erase("carrier")
				m.People.award(m,a,10,"Лечение")
				d.dirty=true
				d.log_event(m,"Выписан №%d"%b.id)
	elif j.type=="repair":
		var r=m.s.rooms[a.pos]
		if r.id!=j.target or m.blocked(a.pos):
			return
		var price=m.C.ROOMS[r.kind][1]*m.C.REPAIR*maxi(1,r.wear-1) if r.wear or r.broken else 0
		if m.unlimited:
			price=0
		if price>m.s.cash and price>0:
			j.reason="Не хватает средств"
			return
		a.working=true
		if not m.Logistics.use(m,"technical",m.STEP/3,j): return
		var tools=m.s.get("v2",false) and not d.facilities.get("shop",[]).is_empty()
		r.effort=r.get("effort",0.0)+m.STEP*(1.2 if "tools" in m.s.get("projects_done",{}) else 1.0)*(m.Logistics.SHOP_RATE if tools else 1.0)
		if r.effort>=O.REPAIR_TIME*maxi(1,r.wear):
			m.Ledger.post(m,-price,"Ремонт",r.id)
			if r.broken:
				d.log_event(m,"Восстановлен модуль №%d"%r.id)
			r.broken=false
			r.wear=0
			if r.has("structure"): r.structure=m.Planning.CAP[r.strength-1]
			r.effort=0.0
			r.service=m.s.time
			m.People.award(m,a,5,"Ремонт")
			d.dirty=true
			m.rebuild(false)
			m.account()
