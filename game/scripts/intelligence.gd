extends RefCounted
const SCREEN=8
const LEAK=55
const SOLVE=0.52
const SUPPRESS=0.24
const BASE_RISK=0.035

static func init(s):
	s.merge({"temporary":0.0,"permanent":0.0,"cohort":{},"agents":{},"cases":{},"investigated":0,"intel_time":0.0,"exits":0,"seen_scp":{}})

static func exposure(s):
	return minf(100,s.permanent+s.temporary)

static func meet(m):
	var s=m.s
	for i in 3:
		var id=s.candidate+i
		if id not in s.cohort:
			s.cohort[id]=m.rng.randf()<(BASE_RISK+exposure(s)/550)

static func intake(m,a):
	var s=m.s
	meet(m)
	if s.cohort.get(a.file,false) and a.role!="d":
		s.agents[a.id]={"group":"CI","objective":"documents","next":s.time+LEAK,"suspicion":0,"known":false,"links":[]}
	s.cohort.clear()
	s.screens.clear()

static func update(m):
	var s=m.s
	meet(m)
	for p in m.chambers:
		var id=s.rooms[p].scp
		if id: s.seen_scp[id]=true
	var growth=maxi(0,m.cells.size()-17)*0.24+maxi(0,s.people.size()-4)*0.45+s.seen_scp.size()*1.6+s.get("surface",{}).size()*1.2
	s.permanent=maxf(s.permanent,minf(55,growth))
	if s.escapes>s.exits:
		s.temporary+=9*(s.escapes-s.exits)
		s.exits=s.escapes
	var isd=0
	var raisa=0
	for a in s.people:
		if a.working and s.tasks.get(a.id,{}).get("type")=="shift":
			if a.role=="isd": isd+=1
			if a.role=="raisa": raisa+=1
		if a.id in s.agents:
			var agent=s.agents[a.id]
			if not agent.known and s.time>=agent.next and a.working:
				agent.next=s.time+LEAK
				agent.suspicion+=1
				s.temporary+=3 if m.ops.facilities.get("archive",[]) else 10
				m.ops.log_event(m,"IA • обнаружена утечка материалов")
	var bonus=1+0.1*mini(3,m.ops.facilities.get("server",[]).size())
	s.temporary=clampf(s.temporary-raisa*SUPPRESS*bonus,0,100)
	s.intel_time+=isd*bonus
	if s.intel_time<SCREEN: return
	s.intel_time=0.0
	for id in s.agents:
		var agent=s.agents[id]
		if agent.known or not agent.suspicion or id not in m.ops.people: continue
		if m.rng.randf()<SOLVE+minf(0.3,0.1*raisa):
			agent.known=true
			m.ops.log_event(m,"ISD • подтверждена связь №%d с CI"%id)
			m.ops.dirty=true
		return
	for id in s.cohort:
		if id not in s.screens:
			s.screens[id]="Требует проверки" if m.rng.randf()<(0.68 if s.cohort[id] else 0.06) else "Замечаний нет"
			return

static func detain(m,d):
	var s=m.s
	if s.alert or s.raiders: return
	for id in s.agents.keys():
		var a=d.people.get(id)
		if not a:
			s.agents.erase(id)
			continue
		if not s.agents[id].known or id in d.jobs or a.has("ride"): continue
		if s.events and a.role=="guard": continue
		var guard=d.pick(m,"guard",a.pos,[id])
		if not guard:
			d.assign(a,"detain",a.pos,"Ожидает СБ")
			continue
		var arrest=s.cases.get(id,{"stage":0,"time":0.0})
		s.cases[id]=arrest
		var room="holding" if arrest.stage==0 else "interrogation"
		var dest=Vector2i.ZERO
		for p in ([] if arrest.stage>=2 else d.facilities.get(room,[])):
			if d.reachable(m,a.pos,p) and d.reserve(p,m.capacity(s.rooms[p])):
				dest=p
				break
		var together=guard.pos==a.pos and guard.next==a.next
		var target=dest if together else a.pos
		if not d.reachable(m,a.pos,target): continue
		d.assign(guard,"detain",target,"Задержание №%d"%id)
		d.assign(a,"detain",target,"Под конвоем")
		if not together or not d.arrived(a,dest): continue
		if dest!=Vector2i.ZERO and arrest.stage==0:
			arrest.stage=1
			continue
		if dest!=Vector2i.ZERO:
			var officer=d.pick(m,"isd",dest,[id])
			if not officer:
				arrest.stage=2
				continue
			d.assign(officer,"detain",dest,"Опрос №%d"%id)
			if not d.arrived(officer,dest): continue
		arrest.time+=0.5
		if arrest.time>=4:
			s.people.erase(a)
			s.cases.erase(id)
			s.agents.erase(id)
			s.investigated+=1
			d.log_event(m,"ISD • дело №%d закрыто • "%id+("передача Фонду" if dest==Vector2i.ZERO else "получены показания"))
			d.dirty=true
			m.account()
