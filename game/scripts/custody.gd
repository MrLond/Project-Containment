extends RefCounted
const REFUSE=50
const BREAKOUT=75
const RIOT=90
const TERM=18
const ISSUE=3

static func update(m):
	var s=m.s
	if s.get("alpha",false): arrivals(m)
	var pressure=0.0
	var count=0
	for a in s.people:
		if a.role!="d" or a.hp<=0: continue
		count+=1
		a.hunger=minf(100,a.hunger+0.78)
		a.fatigue=minf(100,a.fatigue+0.61)
		a.stress=clampf(a.stress+(1.5 if s.alert or a.hunger>70 or a.fatigue>85 else -0.2),0,100)
		pressure+=int(a.hunger>60)+int(a.stress>50)+int(s.rooms[a.home].broken)*2
	var delta=pressure/maxi(1,count)+int(s.alert)+int(count>m.slots.d)+int(m.counts.guard*4<count)*1.5-0.65
	var before=s.get("unrest",0.0)
	s.unrest=clampf(before+delta,0,100)
	if before<RIOT and s.unrest>=RIOT:
		m.ops.log_event(m,"Беспорядки в блоке D")
		if s.speed>1: s.speed=1
		for p in m.cells:
			if s.rooms[p].kind=="block": m.ops.Services.damage(m,p,2,"physical")

static func plan(m,d):
	var s=m.s
	if s.alert:
		for a in d.civilians:
			if a.role in ["engineer","doctor"] and a.id not in d.jobs:
				var p=d.Security.refuge(m,d,a)
				if p!=m.NONE: d.assign(a,"evac",p,"В укрытие")
		return
	if s.get("alpha",false): escorts(m,d)
	for a in d.free.get("d",[]):
		if a.id in d.jobs or a.hp<=0 or a.id in s.study.get("members",[]): continue
		var zone=s.rooms[a.home].zone
		if a.get("until",0)>s.time and a.pos in m.links and s.rooms[a.pos].kind=="solitary":
			d.assign(a,"escort",a.pos,"Изоляция")
			continue
		if s.get("unrest",0)>=BREAKOUT and a.id==d.free.d[0].id:
			var guard=d.pick(m,"guard",a.pos)
			if a.get("stopped",false) and s.time<a.get("decide",0):
				d.assign(a,"escort",a.pos,"Задержан на КПП")
				continue
			if not guard and d.reachable(m,a.pos,Vector2i.ZERO):
				a.flee=true
				d.assign(a,"escort",Vector2i.ZERO,"Побег")
				continue
			if guard:
				for p in d.facilities.get("solitary",[]):
					if s.rooms[p].zone!=zone or not d.reachable(m,a.pos,p): continue
					var together=guard.pos==a.pos
					d.assign(guard,"escort",p if together else a.pos,"Конвой в изолятор",a.id)
					d.assign(a,"escort",p if together else a.pos,"В изолятор",guard.id)
					if d.arrived(a,p):
						a.until=s.time+TERM
						s.unrest=maxf(0,s.unrest-35)
					break
		if a.id in d.jobs: continue
		for key in ["hunger","fatigue","stress"]:
			var need=m.K.NEEDS[key]
			if a[key]<need[2] and a.get("routine","")!=key: continue
			var sites=[a.home] if key=="fatigue" else d.facilities.get(need[0],[])
			for p in sites:
				if zone and s.rooms[p].zone==zone and d.reachable(m,a.pos,p) and d.reserve(p,m.capacity(s.rooms[p])):
					d.assign(a,"needs",p,need[1],key)
					break
			if a.id in d.jobs: break
	if s.events or s.raiders: return
	var armed=d.free.get("guard",[])+d.free.get("rapid",[])
	if armed.size()<2: return
	for p in d.facilities.get("armory",[]):
		for a in armed:
			if a.id not in d.jobs and a.get("gear",0)<s.rooms[p].level and d.reachable(m,a.pos,p):
				d.assign(a,"issue",p,"Получение экипировки")
				return

static func available(m):
	var queued=0
	for job in m.s.convoys: queued+=job.count
	var quota=[m.Rules.D_QUOTA,m.Rules.D_QUOTA,3,0][m.s.ethics]
	return maxi(0,mini(m.slots.d-m.counts.d,quota-m.counts.d)-queued)

static func order(m,n):
	if n<1 or n>available(m): return "Недостаточно мест или квоты"
	var price=n*m.C.STAFF.d[3]
	if not m.unlimited and m.s.cash<price: return "Нет средств"
	if not m.unlimited: m.Ledger.post(m,-price,"Конвой D",n)
	m.s.convoys.append({"due":m.s.time+15,"count":n})
	return ""

static func arrivals(m):
	var s=m.s
	if s.ethics and s.time>=s.review and s.unrest<50 and m.counts.guard>0 and m.slots.d>=m.counts.d:
		s.ethics=0
		m.ops.log_event(m,"EC • ограничения сняты")
	if s.ethics==3 or s.alert or s.raiders or s.sealed: return
	for job in s.convoys.duplicate():
		if job.due>s.time: continue
		var old=m.unlimited
		m.unlimited=true
		var err=m.staff("d")
		m.unlimited=old
		if err: return
		var a=s.people.back()
		a.pos=Vector2i.ZERO
		a.next=a.pos
		a.intake=true
		m.People.register(s,a,"Прибытие D")
		job.count-=1
		m.ops.dirty=true
		if not job.count: s.convoys.erase(job)

static func escorts(m,d):
	for a in d.free.get("d",[]):
		if not a.get("intake",false) or a.id in d.jobs: continue
		if d.arrived(a,a.home):
			a.intake=false
			continue
		var guard=d.people.get(a.get("escort_id",0))
		if not guard or guard.id in d.jobs: guard=d.pick(m,"guard",a.pos)
		var together=guard and guard.pos==a.pos and guard.next==a.next
		var goal=a.home if together else a.pos
		d.assign(a,"escort",goal,"Приём D",0,"Ожидание SECR" if not guard else "")
		if guard:
			a.escort_id=guard.id
			d.assign(guard,"escort",goal,"Доставка D",a.id)

static func equip(m,a):
	a.working=true
	a.issue=a.get("issue",0.0)+m.STEP
	if a.issue>=ISSUE:
		a.gear=m.s.rooms[a.pos].level
		a.issue=0.0
		m.ops.dirty=true
