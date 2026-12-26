extends RefCounted
const A=preload("res://data/alpha.gd")

static func details(m,role,index):
	var seed_value=absi(hash([m.s.world_seed,index,role]))
	var traits=[]
	for pair in A.TRAITS:
		traits.append(pair[seed_value%pair.size()])
		seed_value=seed_value>>1
	var band=A.ACCESS[role]
	return {"traits":traits,"intellect":35+seed_value%61,"fitness":35+(seed_value>>3)%61,"composure":35+(seed_value>>6)%61,"loyalty":35+(seed_value>>9)%61,"discipline":35+(seed_value>>12)%61,"clearance":band[0]+seed_value%(band[1]-band[0]+1),"bonds":{},"discontent":0.0,"off":false}

static func register(s,a,what):
	if a.id not in s.records:
		s.records[a.id]={"name":a.name,"role":a.role,"history":[],"traits":a.traits}
	var h=s.records[a.id].history
	h.append([s.time,what])
	if h.size()>96: h.remove_at(1)

static func pay(m,a):
	return 0 if a.temp or a.role=="d" else roundi(m.C.STAFF[a.role][2]*(1+0.12*(a.qualification-1)))

static func award(m,a,value,action):
	if not m.s.get("alpha",false) or a.temp or a.role=="d": return
	a.experience+=value*(1+A.TRAIT_GAIN*int("Амбициозность" in a.traits))
	if a.qualification<5 and a.experience>=m.HR.XP[a.qualification]:
		a.qualification+=1
		register(m.s,a,"Повышение • "+action)
		m.account()

static func update(m):
	var s=m.s
	var coworkers={}
	var duty={}
	for a in s.people:
		if a.hp<=0 or a.temp or a.role=="d" or a.get("approach",0)>0: continue
		var cycle=int(s.time/A.SHIFT)%3
		var rest=a.shift==cycle and not s.alert and not s.events and a.id not in s.study.get("members",[])
		a.off=rest and m.counts[a.role]>1 and duty.get(a.role,0)<m.counts[a.role]-1
		if a.id in s.study.get("members",[]) or s.requests.values().any(func(req):return a.id in req.members and req.state=="Выдано"): a.off=false
		if a.off: duty[a.role]=duty.get(a.role,0)+1
		var job=s.tasks.get(a.id,{}).get("type","")
		if job=="evac" and not a.get("fleeing",false): register(s,a,"Эвакуация")
		a.fleeing=job=="evac"
		if a.working and int(s.time)%10==0:
			if a.pos in coworkers:
				var peer=coworkers[a.pos]
				for member in [a,peer]:
					var other=a if member.id==peer.id else peer
					var gain=2 if "Общительность" in member.traits else 1
					if member.stress>70 or "Замкнутость" in member.traits and member.stress>45: gain=-1
					member.bonds[other.id]=clampi(member.bonds.get(other.id,0)+gain,-10,10)
			coworkers[a.pos]=a
		if s.alert or a.pos in m.danger:
			a.stress=clampf(a.stress+(50-a.composure)/50.0+0.4*int("Трусость" in a.traits)-0.3*int("Храбрость" in a.traits or "Хладнокровие" in a.traits),0,100)
		a.fatigue=clampf(a.fatigue+(55-a.fitness)/180.0,0,100)
		var strain=int(s.arrears>0)*2+int(a.fatigue>85)+int(a.stress>70)+int(s.residents>s.beds)+int(a.pos in m.danger)
		a.discontent=clampf(a.discontent+strain*(1.3-a.loyalty/130.0)-0.65,0,100)
		if a.discontent>=95 and not a.get("leaving",false) and m.counts[a.role]>1:
			a.leaving=true
			register(s,a,"Заявление об уходе")
			m.ops.log_event(m,"№%d • намерен уйти"%a.id)

static func shifts(m,d):
	var s=m.s
	for a in d.people.values():
		if a.temp or a.role=="d" or a.id in d.jobs or a.hp<d.maximum(m,a): continue
		if a.get("leaving",false) and not a.has("ride") and a.id not in s.study.get("members",[]) and a.id!=s.study.get("porter"):
			a.gear=0
			if d.arrived(a,Vector2i.ZERO):
				register(s,a,"Уволен")
				s.people.erase(a)
				s.resigned+=1
				d.dirty=true
				m.account()
			else: d.assign(a,"exit",Vector2i.ZERO,"Сдача имущества и выход")
		elif a.off and not s.alert and not s.events and a.hunger<45 and (a.stress>1 or a.fatigue>30):
			var kind="dorm" if a.fatigue>30 else "lounge"
			for p in d.facilities.get(kind,[]):
				if d.reachable(m,a.pos,p) and d.reserve(p,m.capacity(s.rooms[p])):
					d.assign(a,"needs",p,"Межсменный отдых","fatigue" if kind=="dorm" else "stress")
					break
