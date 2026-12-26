extends RefCounted
const K=preload("res://data/core.gd")

static func profile(m,role,index):
	var level=1+index%3
	if m.s.get("v2",false) and m.s.get("admin_work",0)>0 and index%5==0: level=4
	var result={"file":index,"age":21+index*7%36,"name":K.NAMES[index%K.NAMES.size()]+" "+["А.","В.","С.","Д.","Е."][int(index/3.0)%5],"qualification":level,"specialty":K.SPECIALTIES[index%3],"clearance":mini(4,K.CLEARANCE.get(role,2)+int((level>=3 or role=="science" and m.s.get("v2",false) and index%2==0) and role!="d")),"class_id":"D" if role=="d" else "B" if role=="admin" else "C","experience":0.0,"expertise":{},"fatigue":0.0,"stress":0.0,"hunger":0.0,"hygiene":0.0,"shift":index%3}
	if m.s.get("alpha",false): result.merge(m.People.details(m,role,index),true)
	return result

static func hire(m,role,index):
	if role=="d" and m.s.get("alpha",false): return "Закажите конвой D"
	if role=="mtf" or role not in m.C.STAFF or index not in range(m.HR.pool(m)):
		return "Нет такого кандидата"
	var result=m.staff(role)
	if result and not m.s.get("v2",false) and role=="engineer" and not m.slots.engineer and not m.counts.engineer and (m.s.cash>=m.C.STAFF.engineer[3] or m.unlimited):
		m.s.people.append(m.agent(role,Vector2i.ZERO))
		m.s.cash-=0 if m.unlimited else m.C.STAFF.engineer[3]
		m.account()
		result=""
	if result:
		return result
	var a=m.s.people.back()
	a.merge(profile(m,role,m.s.candidate+index),true)
	if m.s.get("alpha",false): m.People.register(m.s,a,"Найм")
	if m.s.get("v2",false): m.Intel.intake(m,a)
	m.s.candidate+=3
	m.s.seed_state=m.rng.state
	a.pos=Vector2i.ZERO
	a.next=a.pos
	a.approach=K.INTAKE
	m.ops.dirty=true
	return ""

static func step(m,a):
	if a.get("approach",0)>0:
		a.approach=maxf(0,a.approach-m.STEP)
		if a.approach==0:
			m.ops.dirty=true
		return true
	if not m.s.get("alpha",false) and a.working and m.s.tasks.get(a.id,{}).get("type") not in ["course","needs"]:
		a.experience+=m.STEP
		if m.s.get("v2",false) and a.qualification<5 and a.experience>=m.HR.XP[a.qualification]:
			a.qualification+=1
	return false

static func vitals(m):
	for a in m.s.people:
		if a.temp or a.role=="d" or a.hp<=0 or a.get("approach",0)>0:
			continue
		var strain=1.0 if int(m.s.time/20.0)%3==a.shift else 0.65
		for key in K.NEEDS:
			if key=="hygiene" and m.s.get("v2",false): continue
			var change=strain if key!="stress" else 2.0 if m.s.alert or a.pos in m.danger else 0.3
			a[key]=minf(100,a[key]+change)

static func plan(m,d):
	for a in d.people.values():
		if a.id in d.jobs or a.temp or a.role=="d" or a.get("approach",0)>0 or a.hp<=0:
			continue
		if m.s.alert or a.pos.y in m.s.hot or a.role in ["guard","rapid"] and (m.s.events or m.s.raiders):
			continue
		var choice=""
		var urgency=1.0
		var dest=m.NONE
		for key in K.NEEDS:
			if key=="hygiene" and m.s.get("v2",false): continue
			var need=K.NEEDS[key]
			var score=a[key]/(need[2]+a.shift*3)
			if a.get("routine","")==key:
				score=10
			if score<urgency:
				continue
			for p in d.facilities.get(need[0],[]):
				if m.s.get("alpha",false) and m.s.rooms[p].dept=="block": continue
				if d.used.get(p,0)<m.capacity(m.s.rooms[p]) and d.reachable(m,a.pos,p):
					choice=key
					dest=p
					urgency=score
					break
		if choice:
			d.reserve(dest,m.capacity(m.s.rooms[dest]))
			d.assign(a,"needs",dest,K.NEEDS[choice][1],choice)
		elif m.s.get("v2",false) and m.HR.training(m,d,a):
			continue
		elif a.role in ["service","admin","keeper","rapid","isd","raisa"]:
			var p=a.home
			if a.role=="service" and m.s.get("alpha",false):
				var worst=0.0
				for q in m.cells:
					var dirt=m.s.rooms[q].get("dirt",0.0)
					if dirt>worst and not m.s.rooms[q].scp and m.s.rooms[q].kind not in ["archive","armory","block"] and d.reachable(m,a.pos,q):
						worst=dirt
						p=q
			if a.role=="keeper" and m.chambers:
				var q=m.chambers[int(m.s.time/12.0)%m.chambers.size()]
				if d.reachable(m,a.pos,q):
					p=q
			d.assign(a,"shift",p,{"isd":"Проверка досье","raisa":"Защита данных","admin":"Отчётность","service":"Обслуживание","keeper":"Проверка условий","rapid":"Дежурство ГБР"}[a.role])

static func perform(m,d,a,j):
	if j.type=="course":
		m.HR.learn(m,a)
	elif j.type=="needs":
		if m.s.rooms[a.pos].broken or not m.s.rooms[a.pos].get("powered",true):
			d.dirty=true
			return
		a.working=true
		var k=j.target
		if k=="hunger" and not m.Logistics.use(m,"food",m.STEP/K.NEEDS[k][3],j):
			a.working=false
			return
		a.routine=k
		a[k]=maxf(0,a[k]-m.STEP*100/K.NEEDS[k][3])
		if a[k]<=0:
			a.erase("routine")
			d.dirty=true
	elif j.type=="shift":
		a.working=a.role!="rapid" and m.s.rooms[a.pos].get("powered",true)
		if a.working and a.role=="service" and m.s.get("alpha",false): m.s.rooms[a.pos].dirt=0.0
		if a.working and a.role=="keeper":
			m.s.rooms[a.pos].inspected=m.s.time
