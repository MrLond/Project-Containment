extends "res://scripts/building.gd"

var income := 0.0
var expense := 0.0
var research := 0.0
var wages := 0.0
var counts := {}
var slots := {}

func account():
	research = 0
	if s.get("v2",false): HR.census(self)
	income = s.rules[0] if s.get("alpha",false) else C.BASE
	expense = 0
	wages = 0
	for role in C.STAFF:
		counts[role] = 0
		slots[role] = 0
	for r in s.rooms.values():
		expense += C.ROOMS[r.kind][2]*(1+0.2*(r.level-1))
		for role in C.STAFF:
			if Site.home(self,role) == r.kind and not (s.get("v2",false) and r.broken):
				slots[role] += capacity(r)
		if r.scp and not s.get("shipments",{}).get(r.scp,{}).get("loaded",false) and not r.get("fault","") and not r.broken and not s.locked.has(r.zone) and not r.scp in s.events and not r.scp in s.stolen:
			income += C.OBJECTS[r.scp][3]
		if r.scp:
			expense += C.OBJECTS[r.scp][4]
	for a in s.people:
		if a.temp:
			continue
		counts[a.role] += 1
		if a.hp > 0:
			if a.working and a.role=="admin" and not s.get("v2",false):
				income+=preload("res://data/core.gd").ADMIN
			if a.working and a.role=="service":
				expense-=preload("res://data/core.gd").SAVINGS
			wages += People.pay(self,a) if s.get("alpha",false) else C.STAFF[a.role][2]
			if a.role in ["science","d"] and a.id in s.get("study",{}).get("members",[]) and a.working and s.get("study",{}).get("stage",-1)==3 and a.pos in s.rooms and not blocked(a.pos):
				var r = s.rooms[s.study.home]
				if r.scp and not r.broken and r.scp not in s.events and r.scp not in s.stolen:
					research += (C.RESEARCH if a.role == "science" else C.ASSIST)*s.rooms[a.home].level
	income += research
	expense += wages
	s.rate = [income,expense,research,wages]

func agent(role, home, temp = false):
	s.uid += 1
	var person={"id":s.uid,"role":role,"home":home,"pos":home,"next":home,"goal":home,"progress":0.0,
	"hp":float(C.STAFF[role][4]+(30*s.training[1] if role == "guard" else 0)),"temp":temp,"working":false,"wait":0.0,"cool":0.0,"shot":0.0,"facing":1}

	if s.get("core",false):
		person.merge(RosterData.profile(self,role,s.uid))
	return person

const RosterData=preload("res://scripts/roster.gd")

func staff(role, add = true) -> String:
	if s.get("core",false) and role=="engineer" and not add and counts.engineer<=1 and not slots.engineer:
		return "Сначала постройте мастерскую"
	if s.get("core",false) and role=="mtf":
		return "МОГ вызывается через центр управления"
	var data = C.STAFF[role]
	if add:
		if s.get("v2",false):
			if role!="d" and s.residents>=s.beds: return "Нет свободной койки в общежитии"
			if counts[role]>=slots[role]: return "Нет рабочего места • "+C.ROOMS[Site.home(self,role)][0]
		if not unlimited and s.cash < data[3]:
			return "Не хватает средств"
		for p in cells:
			if s.get("v2",false) and (s.rooms[p].broken or role=="d" and not s.rooms[p].zone): continue
			if s.rooms[p].kind != Site.home(self,role):
				continue
			var used = 0
			for a in s.people:
				if a.home == p:
					used += 1
			if used < capacity(s.rooms[p]):
				Ledger.post(self,0 if unlimited else -data[3],"Найм",role)
				s.people.append(agent(role,p))
				account()
				return ""
		return "Нужно свободное место • "+C.ROOMS[Site.home(self,role)][0]
	for i in range(s.people.size()-1,-1,-1):
		var a = s.people[i]
		if a.role == role and not a.temp and not blocked(a.pos) and not a.has("ride") and a.id not in s.get("cases",{}):
			if s.get("study",{}).get("porter")==a.id and s.study.get("carrying",false): return "Дождитесь возврата контейнера"
			if s.get("alpha",false):
				if a.role=="d": return "Используйте перевод группы"
				a.leaving=true
				self.ops.dirty=true
				return ""
			s.people.remove_at(i)
			if s.has("tasks"):
				s.tasks.erase(a.id)
			account()
			return ""
	return "Нет доступных сотрудников"

func locate(id):
	for p in chambers:
		if s.rooms[p].scp == id:
			return p
	return NONE

func acquire(id, target = NONE) -> String:
	var data = C.OBJECTS[id]
	if locate(id) != NONE:
		return "Уже в комплексе"
	if not unlimited and s.cash < data[2]:
		return "Не хватает средств"
	for p in chambers:
		var r = s.rooms[p]
		var matches=preload("res://scripts/foundation.gd").suitable(self,r,id) if s.get("core",false) else r.kind==data[0]
		if target in [NONE,p] and matches and not r.scp and not blocked(p) and not r.broken and step(Vector2i.ZERO,p) != NONE:
			r.scp = id
			r.fed=s.time
			r.fault=""
			Ledger.post(self,0 if unlimited else -data[2],"Приём",id)
			s.stats.acquired += 1
			account()
			return ""
	if s.get("v2",false): return "Не готов проект • SCP-"+id
	return "Нужна доступная камера "+data[0].to_upper()+" ×"+str(preload("res://data/core.gd").SUPPLY[id][1])
