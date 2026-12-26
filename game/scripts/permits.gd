extends RefCounted

static func can_read(m,a,id):
	return a.role!="d" and a.clearance>=m.Rules.RIGHTS[id][3]

static func check(m,d,id,members):
	var s=m.s
	var req=m.Rules.RIGHTS[id]
	var base=5
	for uid in members:
		var a=d.people[uid]
		if a.role=="science":
			if a.qualification<req[4]: return "Нужна квалификация "+m.HR.RANKS[req[4]-1]
			base=mini(base,a.clearance)
	if base>=req[2] and req[2]<4: return ""
	var request=s.requests.get(id,{})
	if request and request.members!=members:
		if request.members.all(func(uid):return uid in d.people and d.people[uid].hp>0 and not d.people[uid].get("leaving",false)):
			return "Ожидается согласованная группа"
		s.requests.erase(id)
		request={}
	if not request:
		var delay=4 if s.get("investigators",0) and s.get("archivists",0) else 12
		request={"members":members.duplicate(),"level":req[2],"base":base,"ready":s.time+delay,"due":s.time+m.Rules.PERMIT_TIME,"state":"Проверка","office":"ISD / RAISA" if delay==4 else "Внешняя проверка"}
		s.requests[id]=request
		d.log_event(m,"RSC • требуется разрешение на SCP-"+id)
	if s.time>=request.due: request.state="Просрочено"
	if request.state=="Проверка" and s.time>=request.ready:
		request.state="Передано O5" if request.level>=5 else "Решение директора"
	if request.state=="Выдано": return ""
	return request.state+" • эксперимент SCP-"+id

static func decide(m,id,decision):
	var s=m.s
	if id not in s.requests: return "Заявка закрыта"
	var req=s.requests[id]
	if decision=="Повторить":
		if req.state not in ["Отклонено","Просрочено","Отложено"]: return "Заявка активна"
		s.requests.erase(id)
		return ""
	if req.state not in ["Решение директора","Отложено"] or req.level>4 or s.time>=req.due: return "Нет полномочий или срок истёк"
	for uid in req.members:
		var a=m.ops.people.get(uid)
		if not a or a.hp<=0 or a.get("leaving",false) or s.agents.get(uid,{}).get("known",false): return "Состав изменился"
	req.state=decision
	m.ops.dirty=true
	m.ops.log_event(m,"RSC • SCP-"+id+" • "+decision)
	return ""
