extends RefCounted

const Inc = preload("res://scripts/incidents.gd")

static func command(m,key,zone=0):
	var s = m.s
	if not m.controls:
		return "Нет центра управления"
	m.ops.dirty=true
	match key:
		"local":
			if zone in s.local:
				s.local.erase(zone)
			else:
				s.local[zone]=true
			m.ops.log_event(m,("Локальная тревога • " if zone in s.local else "Отбой • ")+m.ops.O.DEPTS[zone])
		"lock":
			if zone not in s.locked:
				for p in m.cells:
					if s.rooms[p].zone==zone:
						for q in m.links[p]:
							if s.rooms[q].kind=="gate" and s.rooms[q].broken:
								return "Отказ шлюза"
			if s.locked.has(zone):
				s.locked.erase(zone)
			else:
				s.locked[zone] = true
			m.routes.clear()
			m.account()
		"alert","siren":
			s[key] = not s[key]
			if key=="alert":
				m.ops.log_event(m,"Общая тревога" if s.alert else "Отбой общей тревоги")
		"call":
			if s.eta > 0 or s.stay > 0:
				return "Отряд уже направлен"
			if s.cash < m.C.CALL:
				return "Недостаточно средств"
			s.cash -= m.C.CALL
			s.eta = 10.0
	return ""

static func train(m,i):
	if m.s.training[i]>=3 or m.s.cash < m.C.TRAIN:
		return "Недостаточно средств или достигнут максимум"
	m.s.training[i] += 1
	m.s.cash -= m.C.TRAIN
	if i == 1:
		for a in m.s.people:
			if a.role=="guard" and a.hp>0:
				a.hp += 30
	return ""

static func dispatch(m):
	var s = m.s
	if s.eta > 0:
		s.eta -= m.STEP
		if s.eta <= 0.001:
			s.eta = 0
			s.stay = 65.0
			s.people.append(m.agent("mtf",Vector2i.ZERO,true))
			Inc.log_event(m,"Прибыла Эпсилон-11")
	elif s.stay > 0:
		s.stay -= m.STEP
		if s.stay <= 0:
			s.people = s.people.filter(func(a): return not a.temp)

static func damage(m,a):
	if a.hp > 0:
		return false
	if not a.get("dead",false):
		m.ops.Security.loss(m,a,a.get("cause","Прочее"))
		a.dead = true
		m.ops.dirty=true
		a.working = false
		a.wait = 8.0
		m.s.stats.deaths += 1
	a.wait -= m.STEP
	if a.role!="d" and not a.temp and a.wait <= 0 and m.s.cash >= m.C.STAFF[a.role][3]:
		m.s.cash -= m.C.STAFF[a.role][3]
		a.erase("cause")
		a.merge(m.agent(a.role,a.home),true)
		a.dead = false
	return true

static func reachable(m,a,p):
	return m.step(a.pos,p,a.role=="mtf") != m.NONE

static func respond(m,a):
	a.shot -= m.STEP
	a.cool -= m.STEP
	var s = m.s
	if damage(m,a):
		return true
	if not s.events and not s.raiders and not s.alert:
		return false
	var armed = a.role in ["guard","mtf"]
	var target
	var nearest = INF
	for enemy in s.raiders:
		if enemy.has("ride") or not armed or enemy.hp<=0 or enemy.get("approach",0)>0:
			continue
		var dist = a.pos.distance_to(enemy.pos)
		if dist < nearest and reachable(m,a,enemy.pos):
			nearest = dist
			target = enemy
	for e in s.events.values():
		var behavior = m.C.OBJECTS[e.id][6]
		if not armed and behavior != "cure" and not (behavior == "cake" and a.role == "d"):
			continue
		var dist = a.pos.distance_to(e.pos)
		if dist < nearest and reachable(m,a,e.pos):
			nearest = dist
			target = e
	if not target:
		if s.alert and armed and not s.events:
			a.goal = Vector2i.ZERO
			m.Work.travel(m,a,1.4)
			return true
		return false
	a.working = false
	a.wait = 0
	a.goal = target.pos
	var shooting = target.has("hp") or m.C.OBJECTS[target.id][6] == "ball"
	var in_range = a.pos == a.goal or (shooting and armed and a.pos.y==a.goal.y and a.goal in m.links[a.pos] and m.blocked(a.pos)==m.blocked(a.goal))
	if not in_range:
		var boost = 1.4 if s.alert else 1.0
		m.Work.travel(m,a,m.C.STAFF[a.role][5]*boost*(1+0.22*s.training[2]))
	elif a.cool<=0:
		a.cool = 0.75
		if a.pos.x != a.goal.x:
			a.facing = signi(a.goal.x-a.pos.x)
		if shooting:
			a.shot = 0.24
		else:
			a.working = true
		var hit = m.C.STAFF[a.role][6]*(1+0.3*s.training[0])
		if target.has("hp"):
			target.hp -= hit
		else:
			target.amount -= hit if armed else 28
	return true

static func upkeep(m):
	var s = m.s
	var heal = m.locate("500")
	if heal != m.NONE and not m.blocked(heal) and "500" not in s.events and "500" not in s.stolen:
		for a in s.people:
			if a.hp>0 and a.hp<m.C.STAFF[a.role][4]:
				a.hp = minf(a.hp+4,m.C.STAFF[a.role][4])
				break
