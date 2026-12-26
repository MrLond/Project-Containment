extends RefCounted

const Inc = preload("res://scripts/incidents.gd")

static func attempt(m):
	var value = 0
	for p in m.chambers:
		var id = m.s.rooms[p].scp
		if id:
			value += m.C.OBJECTS[id][2]
	if value and m.rng.randf() < minf(0.75,0.12+value/65000.0+m.day()*0.015):
		launch(m)

static func launch(m):
	if m.s.raiders:
		return "Штурм уже идёт"
	var goal = choose(m,Vector2i.ZERO)
	if goal == m.NONE:
		return "Нет доступной цели"
	m.s.escaped = false
	if m.s.get("core",false) and m.s.speed>1:
		m.s.speed=1
	for i in mini(6,2+floori(m.day()/6.0)):
		var a = m.agent("guard",Vector2i.ZERO)
		a.role = "raid"
		a.hp = 42.0+minf(32,m.day()*2)
		a.goal = goal
		a.loot = ""
		a.wait = 0.0
		a.approach = m.C.APPROACH+i*1.3+3*int("fence" in m.s.get("surface",{}))+5*int("towers" in m.s.get("surface",{}))
		a.retreat = false
		m.s.raiders.append(a)
	Inc.log_event(m,"Повстанцы Хаоса на подходе к КПП")
	return ""

static func on_site(s,id):
	return id not in s.get("shipments",{}) and not (s.get("study",{}).get("carrying",false) and s.study.id==id)

static func choose(m,pos):
	var best = m.NONE
	var value = 0
	for p in m.chambers:
		var id = m.s.rooms[p].scp
		if not id or not on_site(m.s,id) or id in m.s.stolen or id in m.s.events or m.step(pos,p)==m.NONE:
			continue
		if m.C.OBJECTS[id][2] > value:
			value = m.C.OBJECTS[id][2]
			best = p
	return best

static func tick(m):
	var s = m.s
	if not s.raiders:
		return
	for i in range(s.raiders.size()-1,-1,-1):
		var a = s.raiders[i]
		if a.hp<=0:
			if a.loot:
				s.stolen.erase(a.loot)
				m.account()
			s.raiders.remove_at(i)
			continue
		if a.has("ride"):
			continue
		if a.get("approach",0.0)>0:
			a.approach = snappedf(a.approach-m.STEP,m.STEP)
			if a.approach>0:
				continue
			if i==0:
				Inc.log_event(m,"Прорыв КПП • Штурм комплекса")
		a.wait -= m.STEP
		a.cool -= m.STEP
		a.shot -= m.STEP
		if a.wait>0:
			continue
		var enemy = null
		for unit in s.people:
			if not unit.has("ride") and unit.role in ["guard","rapid","mtf"] and unit.hp>0 and (unit.pos==a.pos or (unit.pos in m.links[a.pos] and unit.pos.y==a.pos.y and m.blocked(unit.pos)==m.blocked(a.pos))):
				enemy = unit
				break
		if enemy:
			if a.cool<=0:
				if enemy.pos.x != a.pos.x:
					a.facing = signi(enemy.pos.x-a.pos.x)
				m.ops.Services.harm(m,enemy,10,"Штурм")
				a.shot = 0.24
				a.cool = 0.9
			continue
		if not a.retreat and (a.goal == a.pos or m.step(a.pos,a.goal)==m.NONE or s.rooms[a.goal].scp in s.stolen):
			var id = s.rooms[a.pos].scp
			if id and on_site(s,id) and id not in s.events and id not in s.stolen:
				a.loot = id
				s.stolen[id] = true
				m.account()
				a.retreat = true
				Inc.log_event(m,"Перехватите носителя SCP-"+id)
			else:
				a.goal = choose(m,a.pos)
				a.retreat = a.goal == m.NONE
		if a.retreat:
			a.goal = Vector2i.ZERO
			if a.pos == Vector2i.ZERO:
				if a.loot:
					s.rooms[m.locate(a.loot)].scp = ""
					s.stolen.erase(a.loot)
					s.escaped = true
					s.loss += 24.0
					if s.get("core",false):
						m.Ledger.trust(m,-m.K.TRUST_COST.theft,"Похищение")
						m.Foundation.issue(m)
					Inc.log_event(m,"Похищен SCP-"+a.loot)
				s.raiders.remove_at(i)
				continue
		m.Work.travel(m,a,0.65 if a.loot else 0.86)
	if not s.raiders and not s.escaped:
		s.stats.defended += 1
		Inc.log_event(m,"Штурм отражён")
