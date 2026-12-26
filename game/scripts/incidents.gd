extends RefCounted

static func log_event(m,text):
	if m.s.get("alpha",false): m.s.chronicle.append([m.s.time,m.s.era,text])
	m.s.log.push_front("Д%02d  %s" % [m.day(),text])
	if m.s.log.size() > m.ops.O.LOG_SIZE:
		m.s.log.pop_back()
	m.notice.emit(text)

static func breach(m,id,cause="Ручной запуск"):

	var p = m.locate(id)
	if m.s.get("study",{}).get("carrying",false) and id==m.s.study.id: return "Контейнер в пути"
	if p == m.NONE or id in m.s.events or id in m.s.stolen:
		return "Объект недоступен"
	m.s.events[id] = {"id":id,"cause":cause,"pos":p,"home":p,"prev":m.NONE,"age":0.0,"delay":1.5,"amount":float(m.C.OBJECTS[id][7]),"spread":[p]}
	m.s.stats.breaches += 1
	if m.s.get("core",false):
		m.Ledger.trust(m,-m.K.TRUST_COST.incident,"Нарушение SCP-"+id)
		if m.s.speed>1:
			m.s.speed=1
	m.account()
	if not m.s.get("core",false):
		log_event(m,"Зона %d  /  нарушение SCP-%s" % [m.s.rooms[p].zone,id])
	return ""

static func risk(m,id):
	var p = m.locate(id)
	var d = m.C.OBJECTS[id]
	var risk_value = d[5]*(1+minf(1.0,m.day()*0.02))/m.s.rooms[p].level
	if d[6]=="cake" and m.counts.d == 0:
		risk_value *= 2.4
	if d[6]=="clock" and m.counts.guard < 2:
		risk_value *= 2
	risk_value*=1+m.s.rooms[p].wear
	if m.blocked(p):
		risk_value *= 0.4
	return risk_value

static func check(m):
	for p in m.chambers:
		var id = m.s.rooms[p].scp
		if id and id not in m.s.events and id not in m.s.stolen and m.rng.randf() < risk(m,id):
			breach(m,id)
			break

static func tick(m):
	for id in m.s.events.keys():
		var e = m.s.events[id]
		e.age += m.STEP
		e.delay -= m.STEP
		if e.amount <= 0:
			m.s.events.erase(id)
			if m.s.get("core",false):
				m.Ledger.trust(m,m.K.TRUST_COST.resolved,"Контроль восстановлен")
				m.s.rooms[e.home].fed=m.s.time
			m.account()
			log_event(m,"Восстановлено содержание SCP-"+id)
			continue
		if e.delay > 0:
			continue
		e.delay = 1.0
		match m.C.OBJECTS[id][6]:
			"cure": audit(m,e)
			"clock": overload(m,e)
			"ball": bounce(m,e)
			"lure": lure(m,e)
			"cake": multiply(m,e)

static func audit(m,e):
	for a in m.s.people:
		if a.pos == e.home and a.hp>0:
			a.hp = maxf(a.hp,m.C.STAFF[a.role][4])
			e.amount = 0

static func overload(m,e):
	m.ops.Services.damage(m,e.home,2)
	e.delay = 3
	for a in m.s.people:
		if a.pos == e.home and a.hp>0:
			m.ops.Services.harm(m,a,4,"Нарушение содержания")

static func bounce(m,e):
	var options = []
	for q in m.links[e.pos]:
		if m.blocked(q) == m.blocked(e.pos):
			options.append(q)
	if options.size()>1:
		options.erase(e.prev)
	e.prev = e.pos
	if options:
		e.pos = options[m.rng.randi_range(0,options.size()-1)]
	e.delay = maxf(0.35,1.1-e.age*0.02)
	for a in m.s.people:
		if not a.has("ride") and a.pos == e.pos and a.hp>0:
			m.ops.Services.harm(m,a,17,"Нарушение содержания")
	if m.s.rooms[e.pos].kind not in ["entry","control"] and m.rng.randf()<0.2:
		m.ops.Services.damage(m,e.pos,2)

static func lure(m,e):
	for a in m.s.people:
		if not a.has("ride") and a.role in ["science","d"] and not m.s.alert and m.s.rooms[a.pos].kind!="shelter" and m.step(a.pos,e.pos)!=m.NONE:
			a.goal = e.pos
			a.wait = 1.2
			a.working = false
			if a.pos == e.pos:
				m.ops.Services.harm(m,a,14,"Нарушение содержания")

static func multiply(m,e):
	e.delay = 4
	e.amount = minf(600,e.amount+24)
	for p in e.spread:
		for q in m.links[p]:
			if q not in e.spread and m.blocked(q)==m.blocked(p):
				e.spread.append(q)
				if m.s.rooms[q].kind not in ["control","entry"]:
					m.ops.Services.damage(m,q,2)
				return
