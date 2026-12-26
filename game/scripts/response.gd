extends RefCounted

const Inc = preload("res://scripts/incidents.gd")

static func command(m,key,zone=0):
	var s = m.s
	if not m.controls and not (key=="alert" and (s.alert or s.get("alpha",false))):
		return "Нет центра управления"
	m.ops.dirty=true
	if s.get("core",false) and key in ["breach","raid"]:
		return "Локальная тревога включается автоматически"
	match key:
		"alert","breach","raid":
			if key==s.alarm_mode:
				set_alarm(m,"")
			elif key=="breach" and not s.events:
				return "Нет нарушений содержания"
			elif key=="raid" and not s.raiders:
				return "Нападение не обнаружено"
			else:
				set_alarm(m,key)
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
		"siren":
			s.siren=not s.siren
		"call":
			if s.get("core",false) and not s.events and not s.raiders:
				return "Нет активной угрозы"
			if s.eta > 0 or s.stay > 0 or s.people.any(func(unit): return unit.temp):
				return "Отряд уже направлен"
			if not m.unlimited and s.cash < m.C.CALL:
				return "Недостаточно средств"
			m.Ledger.post(m,0 if m.unlimited else -m.C.CALL,"Вызов МОГ")
			s.eta = 5.0 if "pad" in s.get("surface",{}) else 10.0
		_:
			return "Неизвестная команда"
	return ""

static func set_alarm(m,mode):
	var s=m.s
	var names=m.ops.O.ALARMS
	if s.alarm_mode:
		m.ops.log_event(m,"Отбой • "+names[s.alarm_mode])
	s.alarm_mode=mode
	s.alert=mode!=""
	m.ops.dirty=true
	if mode:
		m.ops.log_event(m,"Тревога • "+names[mode])

static func review_alarm(m):
	var s=m.s
	if s.alarm_mode=="breach" and not s.events:
		set_alarm(m,"raid" if s.raiders else "")
	elif s.alarm_mode=="raid" and not s.raiders:
		set_alarm(m,"breach" if s.events else "")

static func train(m,i):
	if m.s.training[i]>=3 or not m.unlimited and m.s.cash < m.C.TRAIN:
		return "Недостаточно средств или достигнут максимум"
	m.s.training[i] += 1
	m.Ledger.post(m,0 if m.unlimited else -m.C.TRAIN,"Подготовка")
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
		if s.get("core",false) and not s.events and not s.raiders:
			s.stay=0
		if s.stay <= 0 and not s.get("core",false):
			s.people = s.people.filter(func(a): return not a.temp)

	if s.get("core",false):
		for i in range(s.people.size()-1,-1,-1):
			var a=s.people[i]
			if a.hp<=0 and a.get("dead",false) or a.temp and s.stay<=0 and m.ops.arrived(a,Vector2i.ZERO):
				s.people.remove_at(i)
				m.ops.dirty=true
				m.account()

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
	if not m.s.get("core",false) and a.role!="d" and not a.temp and a.wait <= 0 and m.s.cash >= m.C.STAFF[a.role][3]:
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
	if a.temp and s.get("core",false) and s.stay<=0:
		a.goal=Vector2i.ZERO
		m.Work.travel(m,a,1.3)
		return true
	if not s.events and not s.raiders and not s.alert:
		return false
	var armed = a.role in ["guard","rapid","mtf"]
	var target
	var nearest = INF
	var intercept=false
	for enemy in s.raiders:
		if enemy.has("ride") or not armed or enemy.hp<=0 or enemy.get("approach",0)>0:
			continue
		var dist = a.pos.distance_to(enemy.pos)
		var carrier=(s.get("core",false) or s.alarm_mode=="raid") and not enemy.get("loot","").is_empty()
		if (carrier and not intercept or carrier==intercept and dist<nearest) and reachable(m,a,enemy.pos):
			intercept=carrier
			nearest = dist
			target = enemy
	# During an assault, intercept at the checkpoint even before first contact.
	if armed and (s.alarm_mode=="raid" or s.get("core",false) and a.role=="guard") and not target and s.raiders.any(func(unit): return unit.get("approach",0)>0) and reachable(m,a,Vector2i.ZERO):
		a.working=false
		a.wait=0
		a.goal=Vector2i.ZERO
		m.Work.travel(m,a,1.4)
		return true
	var prefer_scp=armed and (s.alarm_mode=="breach" or s.get("core",false) and a.role in ["rapid","mtf"])
	if prefer_scp:
		nearest=INF
	for e in s.events.values():
		if s.get("core",false) and not e.get("detected",false):
			continue
		if armed and (s.alarm_mode=="raid" or s.get("core",false) and a.role=="guard") and target:
			break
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
		var boost = 1.4 if s.alert or a.role=="rapid" and s.get("response",false) else 1.0
		m.Work.travel(m,a,m.C.STAFF[a.role][5]*boost*(1+0.22*s.training[2]))
	elif a.cool<=0:
		a.cool = 0.75
		if a.pos.x != a.goal.x:
			a.facing = signi(a.goal.x-a.pos.x)
		if shooting:
			a.shot = 0.24
		else:
			a.working = true
		var hit = m.C.STAFF[a.role][6]*(1+0.15*a.get("gear",0))*(1+0.3*s.training[0])
		if target.has("hp"):
			target.hp -= hit
		else:
			target.amount -= hit if armed else 28
	return true

static func upkeep(m):
	var s = m.s
	if s.get("core",false):
		return
	var heal = m.locate("500")
	if heal != m.NONE and not m.blocked(heal) and "500" not in s.events and "500" not in s.stolen:
		for a in s.people:
			if a.hp>0 and a.hp<m.C.STAFF[a.role][4]:
				a.hp = minf(a.hp+4,m.C.STAFF[a.role][4])
				break
