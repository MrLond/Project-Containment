extends RefCounted
const RANKS=["Trainee","Junior","Specialist","Senior","Expert"]
const XP=[0,50,140,300,720]
const COURSE=16.0
const INTAKE_PERIOD=90
const AUTO_FLOOR=8000
const MIN_RANK=2

static func census(m):
	var s=m.s
	s.beds=0
	s.residents=0
	for r in s.rooms.values():
		if r.kind=="dorm" and not r.broken: s.beds+=m.capacity(r)
	for a in s.people:
		if not a.temp and a.role!="d": s.residents+=1
	s.merge({"recruit":{},"round":0,"admin_work":0,"screens":{}})

static func pool(m):
	if m.s.get("alpha",false) and not m.s.admin_work: return 1
	return 3 if not m.s.get("v2",false) else mini(3,2+m.s.admin_work)

static func update(m):
	var s=m.s
	s.admin_work=0
	for a in s.people:
		if a.working and a.role=="admin": s.admin_work+=1
		if not a.temp and a.role!="d" and (s.residents>s.beds or m.slots[a.role]<m.counts[a.role]):
			a.stress=minf(100,a.stress+0.7)
	if s.time>=s.round+INTAKE_PERIOD:
		s.candidate+=3
		s.round=s.time
		s.screens.clear()
		s.cohort.clear()
	if int(s.time)%10 or s.alert: return
	for role in s.recruit:
		if role=="d" and s.get("alpha",false): continue
		if m.counts[role]>=s.recruit[role] or s.cash-m.C.STAFF[role][3]<s.get("recruit_floor",AUTO_FLOOR): continue
		for i in pool(m):
			if m.Roster.profile(m,role,s.candidate+i).qualification>=s.get("min_rank",MIN_RANK):
				if not m.Roster.hire(m,role,i):
					m.ops.log_event(m,"Автонаём • "+role)
				break

static func training(m,d,a):
	if m.s.alert or a.temp or a.role=="d" or a.qualification>=4 or a.id in d.jobs or m.s.events or m.s.raiders: return false
	for p in d.facilities.get("training",[]):
		if d.reachable(m,a.pos,p) and d.reserve(p,m.capacity(m.s.rooms[p])):
			return d.assign(a,"course",p,"Обучение")
	return false

static func learn(m,a):
	a.working=true
	a.course=a.get("course",0.0)+m.STEP*m.s.rooms[a.pos].level*(0.6+a.get("intellect",50)/125.0)
	if a.course>=COURSE:
		a.course=0.0
		a.qualification=mini(4,a.qualification+1)
		if m.s.get("alpha",false): m.People.register(m.s,a,"Повышение на курсе")
		m.ops.dirty=true
		m.ops.log_event(m,"№%d • "%a.id+RANKS[a.qualification-1])

static func performance(m,a):
	var needs=maxf(a.hunger,maxf(a.fatigue,a.stress))
	var space=0.7 if m.s.beds<m.s.residents or m.slots[a.role]<m.counts[a.role] else 1.0
	var bonus=m.Rules.TRAIT_GAIN*(1 if "Трудолюбие" in a.get("traits",[]) else -1 if "Лень" in a.get("traits",[]) else 0)
	return (1+bonus)*space*clampf(1.0-(needs-60)/100,0.6,1.0)
