extends RefCounted
const O=preload("res://data/operations.gd")
const ROLES=["science","guard","d"]

static func close(m,d,success,reason):
	var s=m.s
	var t=s.study
	if s.get("alpha",false): s.requests.erase(t.id)
	var value=O.PROTOCOLS[t.id][8] if success else 0
	for p in [t.site,t.home,t.lab,t.gear,t.get("extra",t.lab)]:
		d.used.erase("study"+str(p))
	for uid in t.members:
		var a=d.people.get(uid)
		if a:
			a.working=false
			a.wait=0
			a.goal=a.home
			if a.role=="d":
				a.returning=a.pos!=a.home or a.hp<d.maximum(m,a)
		if d.jobs.get(uid,{}).get("type","")=="test":
			d.jobs.erase(uid)
	s.points[t.id]=s.points.get(t.id,0)+value
	if success and s.get("core",false):
		m.Foundation.complete(m,d,t,value)
	var result="SCP-%s  •  "%t.id+reason+"  +%d"%value
	s.reports.push_front(result)
	if s.reports.size()>30:
		s.reports.pop_back()
	s.completed=s.get("completed",0)+int(success)
	s.failed=s.get("failed",0)+int(not success)
	d.log_event(m,result)
	if not success and t.get("carrying",false) and t.id not in s.stolen:
		# Keep a single chain of custody while releasing the staff and lab reservations.
		t.recall=true
		t.stage=5
		t.elapsed=0.0
		t.members=[]
		t.reason="Возврат после отмены"
		d.dirty=true
	else:
		s.study={}
	s.retry=s.time+O.RETRY
	s.delay=reason
	m.account()

static func request(m,id):
	if m.s.get("knowledge",{}).get(id,0)>=2:
		return "Исследования завершены"
	if m.s.study:
		return "Группа уже занята"
	m.s.priority=id
	m.s.retry=0.0
	m.s.delay="Проверка условий"
	m.ops.dirty=true
	return ""

static func eligible(m,d,p):
	return p in m.s.rooms and not m.s.rooms[p].broken and m.s.rooms[p].get("powered",true) and not m.blocked(p) and not m.s.alert and p.y not in m.s.get("hot",{}) and p not in d.unsafe

static func start(m,d,id):
	var s=m.s
	var c=O.PROTOCOLS[id]
	if s.get("alpha",false) and (id in s.shipments or s.priorities.get(id,2)==0): return "Приостановлено"
	if s.get("knowledge",{}).get(id,0)>=2:
		return "Исследования завершены"
	if id in s.get("sales",{}): return "Передача объекта"
	if c[2] and s.get("unrest",0)>=d.Custody.REFUSE: return "Отказ класса D • недовольство"
	var p=m.locate(id)
	if not eligible(m,d,p) or s.rooms[p].wear or id in s.stolen or s.rooms[p].level<c[10]:
		return "Нет доступа к камере"
	if s.get("core",false) and s.rooms[p].get("fault",""):
		return s.rooms[p].fault
	var facilities={}
	var requirements=["lab",c[3]]
	if s.get("knowledge",{}).get(id,0)==1:
		requirements.append("testlab")
	for kind in requirements:
		for loc in d.facilities.get(kind,[]):
			if eligible(m,d,loc) and not s.rooms[loc].wear and d.reachable(m,loc,p):
				facilities[kind]=loc
				break
		if kind not in facilities:
			return "Нужно помещение • "+m.C.ROOMS[kind][0]
	var dest=facilities[c[3]] if c[4] else p
	var portable=s.get("v2",false) and m.Site.DESIGN[id][6]
	if portable: dest=facilities.get("testlab",facilities.lab)
	var members=[]
	var escort=0
	var subject=0
	for i in 3:
		for n in c[i]:
			var clearance=m.K.CLEAR[id] if i==0 and s.get("core",false) else 0
			var a=d.pick(m,ROLES[i],dest,members,clearance)
			if s.get("alpha",false) and i==0:
				a=null
				var req=s.requests.get(id,{})
				for b in d.free.get("science",[]):
					if b.id in members or b.id in d.jobs or b.qualification<m.Rules.RIGHTS[id][4] or d.health(m,b)<4 or not d.reachable(m,b.pos,dest): continue
					if req and b.id not in req.members: continue
					if not a or a.clearance<b.clearance: a=b
			if not a:
				return "Нет свободных • "+m.C.STAFF[ROLES[i]][0]+(" • допуск %d"%clearance if clearance else "")
			if not eligible(m,d,a.home) or not d.reachable(m,a.pos,a.home):
				return "Нет доступа к рабочему месту"
			members.append(a.id)
			if i==1:
				escort=a.id
			if i==2:
				subject=a.id
				if not d.arrived(a,a.home):
					return "Ожидается возврат D"
	if s.get("core",false) and id=="871":
		var medic=d.pick(m,"doctor",dest,members)
		if not medic:
			return "Нужен врач для контроля"
		members.append(medic.id)
	var porter=members[0]
	if s.get("alpha",false):
		if portable:
			var cnt=d.pick(m,"keeper",p,members,m.Rules.RIGHTS[id][0])
			if not cnt: return "Нужен курьер CNT"
			porter=cnt.id
			members.append(porter)
		var issue=m.Permits.check(m,d,id,members)
		if issue: return issue
	s.study={"id":id,"home":p,"site":dest,"lab":facilities.lab,"gear":facilities[c[3]],"members":members,"guard":escort,"subject":subject,"stage":0,"elapsed":0.0,"reason":"","wounded":false}
	if portable: s.study.porter=porter
	if "testlab" in facilities:
		s.study.extra=facilities.testlab
	s.priority=""
	d.log_event(m,"Начат протокол SCP-"+id)
	return ""

static func recover(m,d,t):
	var s=m.s
	t.members=[]
	t.elapsed+=maxf(0,s.time-t.get("previous",s.time))
	t.previous=s.time
	var a=d.people.get(t.porter)
	if not a and t.porter:
		for passenger in s.people:
			if passenger.id==t.porter and passenger.has("ride"):
				t.reason="Дождитесь высадки из кабины"
				return
	if not a or a.hp<=0:
		t.porter=0
		a=null
	if not eligible(m,d,t.home) or t.id in s.events or t.id in s.stolen:
		t.reason="Ожидается безопасный доступ к хранилищу"
		return
	if a and (a.id in d.jobs or d.health(m,a)!=4):
		t.reason="Курьер занят или ранен"
		if not a.has("ride") and a.pos==a.next:
			t.parcel=a.pos
			t.porter=0
		return
	if not a:
		a=d.pick(m,"keeper",t.parcel,[],m.Rules.RIGHTS[t.id][0]) if s.get("alpha",false) else d.pick(m,"science",t.parcel,[],m.K.CLEAR[t.id])
		if not a:
			t.reason="Нужен свободный курьер с допуском"
			return
		if d.arrived(a,t.parcel):
			t.porter=a.id
	var goal=t.home if t.porter else t.parcel
	if not d.reachable(m,a.pos,goal):
		t.reason="Нет безопасного пути возврата"
		return
	if t.porter and d.arrived(a,t.home) and a.get("depth",0)>=1:
		d.log_event(m,"Возвращён SCP-"+t.id+" после отмены")
		s.study={}
		s.retry=s.time+O.RETRY
		s.delay="Объект возвращён"
		d.dirty=true
		return
	t.members=[a.id]
	t.reason="Возврат в хранилище" if t.porter else "Забрать контейнер"
	d.assign(a,"test",goal,t.reason,t.id)

static func plan(m,d):
	var s=m.s
	if not s.study and s.time>=s.retry and not s.alert:
		var ids=[s.priority] if s.priority else []
		if s.auto and (not ids or s.get("alpha",false)):
			for p in m.chambers:
				var id=s.rooms[p].scp
				if id not in ids and id in O.PROTOCOLS and s.get("knowledge",{}).get(id,0)<2:
					ids.append(id)
			ids.sort_custom(func(a,b):return s.points.get(a,0)<s.points.get(b,0))
			if s.get("alpha",false):
				ids.sort_custom(func(a,b):return s.priorities.get(a,2)>s.priorities.get(b,2))
		s.delay="Нет заявки"
		for id in ids:
			s.delay=start(m,d,id)
			if not s.delay:
				break
	if not s.study:
		return
	var t=s.study
	if t.get("carrying",false):
		var carrier=d.people.get(t.porter)
		if carrier: t.parcel=carrier.pos
		elif not t.has("parcel"): t.parcel=t.site
	if t.get("recall",false):
		recover(m,d,t)
		return
	var c=O.PROTOCOLS[t.id]
	if s.alert or s.get("priorities",{}).get(t.id,2)==0 or t.id in s.events or t.id in s.stolen:
		close(m,d,false,"Прервано • тревога или ЧС")
		return
	for p in [t.site,t.home,t.lab,t.gear,t.get("extra",t.lab)]:
		if not eligible(m,d,p) or not d.reachable(m,t.lab,p):
			close(m,d,false,"Прервано • отказ или нет доступа")
			return
		if m.s.rooms[p].wear:
			close(m,d,false,"Оборудование повреждено")
			return
		d.used["study"+str(p)]=1
	if t.elapsed>O.TIMEOUT:
		close(m,d,false,"Прервано • превышено время сбора")
		return
	var all_here=true
	for uid in t.members:
		var a=d.people.get(uid)
		if not a or a.hp<=0:
			close(m,d,false,"Прервано • потеря участника")
			return
		if t.stage>=5 and uid==t.get("victim",0):
			continue
		if t.stage>=5 and a.role=="doctor" and t.wounded and d.jobs.get(uid,{}).get("type")=="care":
			continue
		if uid in d.jobs or d.health(m,a)<4 or not eligible(m,d,a.home):
			close(m,d,false,"Прервано • участник недоступен")
			return
		var muster=d.people[t.subject].home if t.subject in d.people else t.lab
		if t.has("porter"): muster=t.home
		var p=muster if t.stage in [0,5] else a.home if t.stage==6 else t.site
		if not d.reachable(m,a.pos,p):
			close(m,d,false,"Прервано • путь закрыт")
			return
		all_here=all_here and d.arrived(a,p) and (not s.get("v2",false) or a.get("depth",0)>=1)
		var label=O.STAGES[t.stage]
		if t.subject and a.role=="guard" and t.stage in [0,1,5]:
			label="Конвой D-%d"%t.subject
		d.assign(a,"test",p,label,t.id)
		if t.stage in [1,5]:
			var j=d.jobs[uid]
			j.convoy=true
			# Scientists behind the subject, armed escort at the front.
			var rank=t.members.find(uid)
			if a.role=="doctor":
				rank=c[0]+1
			if t.guard and uid==t.guard:
				rank=t.members.size()-1
			elif uid==t.subject:
				rank=c[0]
			j.slot=(2*rank-t.members.size()+1)*12
	t.elapsed+=maxf(0,s.time-t.get("previous",s.time))
	t.previous=s.time
	t.reason="" if all_here else "Ожидается прибытие группы"
	if not all_here or t.elapsed<[0,0,c[5],c[6],c[7],0,1][t.stage]:
		return
	if t.stage==2 and not t.get("supplied",false):
		if not m.Logistics.use(m,"research",1,t): return
		t.supplied=true
	var lead=d.people[t.members[0]]
	var risk=c[9]
	if s.get("core",false):
		risk*=0.75 if lead.specialty=="Снижение риска" else 1.0
		risk*=clampf((1+lead.fatigue/150+lead.stress/200)/(lead.qualification+lead.expertise.get(t.id,0)),0.25,2)
	if s.get("alpha",false):
		risk*=clampf(1.5-lead.discipline/100.0+m.Rules.TRAIT_GAIN*(int("Безрассудство" in lead.traits)-int("Осторожность" in lead.traits)),0.4,1.6)
	if t.stage==4 and m.rng.randf()<risk:
		var victim=d.people[t.subject if t.subject else t.members[0]]
		var damage=victim.hp if victim.role=="d" and m.rng.randf()<O.SEVERE_RISK else O.DAMAGE
		d.Services.harm(m,victim,damage,"Эксперимент")
		if s.get("core",false) and lead.stress>65 and not s.knowledge.get(t.id,0):
			m.Inc.breach(m,t.id,"Ошибка в ходе первого исследования")
		if victim.hp<=0:
			close(m,d,false,"Потеря испытуемого")
			return
		t.wounded=true
		t.victim=victim.id
	if t.stage==6:
		close(m,d,true,c[11]+(" • травма" if t.wounded else ""))
		return
	if t.has("porter"):
		if t.stage==0:
			t.carrying=true
			t.parcel=t.home
		if t.stage==5: t.carrying=false
	t.stage+=1
	t.elapsed=0.0
