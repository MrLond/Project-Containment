extends RefCounted

static func init(m):
	var s=m.s
	for id in m.C.OBJECTS:
		if m.locate(id)==m.NONE and id in ["500","012","871"]:
			s.orders[id]={"due":s.time+160,"field":true,"mandatory":false,"accepted":false,"status":"Предложение"}
	s.mandates["hold"]={"id":m.s.rooms[Vector2i(-11,0)].scp,"due":s.time+100,"progress":0,"reason":"O5 • обеспечьте содержание 60 с"}

static func target(m,id):
	for p in m.chambers:
		var r=m.s.rooms[p]
		if r.scp or r.broken or m.blocked(p) or m.step(Vector2i.ZERO,p)==m.NONE: continue
		if m.s.shipments.values().any(func(x):return x.home==p): continue
		if m.Foundation.suitable(m,r,id): return p
	return m.NONE

static func obstruction(m,id,p):
	if m.s.sealed or m.s.alert or m.s.raiders: return "КПП закрыт"
	if p not in m.s.rooms or m.s.rooms[p].broken or m.blocked(p) or not m.Foundation.suitable(m,m.s.rooms[p],id): return "Нужно готовое помещение по проекту"
	if not m.counts.guard or not m.counts.keeper: return "Нужны SECR и CNT"
	if id=="914" and m.counts.guard<2: return "Нужны двое SECR"
	if id=="871" and (not m.counts.d or p.y not in m.s.get("coverage",{})): return "Нужны D и обзор этажа"
	var q=Vector2i.ZERO
	for i in m.cells.size()+1:
		if q==p: return ""
		var step=m.step(q,p,false,true)
		if step==m.NONE: return "Заблокирован маршрут у №%d"%m.s.rooms[q].id
		if id=="914" and step.y!=q.y and (m.s.rooms[q].kind=="stairs" or m.s.rooms[q].level<2):
			return "Узкий проход №%d • нужен лифт II"%m.s.rooms[q].id
		q=step
	return "Нет пути"

static func order(m,id,channel):
	var s=m.s
	var out=channel in ["sale","send"]
	if id in s.shipments or out!=(m.locate(id)!=m.NONE) or id in s.events or id in s.stolen or s.study.get("id")==id: return "Объект недоступен"
	if channel in ["sale","buy"] and s.market<=s.time: return "Торги закрыты"
	if channel=="sale" and s.credited.get(id)=="sold": return "Повторная продажа запрещена"
	if channel=="field" and (id not in s.orders or s.orders[id].due<=s.time): return "Предложение истекло"
	if channel=="request" and s.trust<40: return "O5 • доверие ниже 40"
	if channel=="request" and id=="871" and not s.facts: return "Сначала получите научный результат"
	var p=m.locate(id) if out else target(m,id)
	var why=obstruction(m,id,p)
	if why: return why
	var amount=0 if out else m.Relations.price(m,id,false) if channel=="buy" else m.C.OBJECTS[id][2]
	if not m.unlimited and amount>s.cash: return "Не хватает средств"
	if not m.unlimited: m.Ledger.post(m,-amount,"Доставка",id)
	s.orders.erase(id)
	s.requests.erase(id)
	s.shipments[id]={"home":p,"out":out,"channel":channel,"due":s.time+m.Rules.TRANSPORT,"reason":"В пути","porter":0,"guard":0,"loaded":false,"pos":p if out else Vector2i.ZERO,"paid":amount}
	m.ops.log_event(m,"Заказ передачи SCP-"+id)
	return ""

static func finish(m,id,job):
	var s=m.s
	var r=s.rooms[job.home]
	if job.out:
		r.scp=""
		r.fault=""
		if job.channel=="sale":
			m.Ledger.post(m,m.Relations.price(m,id,true),"Продажа",id)
			s.credited[id]="sold"
			s.trace.append({"id":id,"due":s.time+m.rng.randi_range(22,52),"exposed":m.rng.randf()<0.7})
			s.temporary+=12
	else:
		r.scp=id
		r.fed=s.time
		r.staffed=s.time
		r.fault=""
		s.stats.acquired+=1
		if id not in s.credited:
			m.Ledger.trust(m,3,"Размещение SCP-"+id)
			s.credited[id]="placed"
	s.shipments.erase(id)
	s.temporary+=4
	m.ops.log_event(m,"Передача завершена • SCP-"+id)
	m.account()

static func plan(m,d):
	var s=m.s
	for id in s.shipments.keys():
		var j=s.shipments[id]
		if s.time<j.due: continue
		var p=j.home
		var a=d.people.get(j.porter)
		if j.loaded and a: j.pos=a.pos
		j.reason=obstruction(m,id,p)
		if j.reason: continue
		if not a or a.id in d.jobs or d.health(m,a)<4:
			if a and a.has("ride"): continue
			j.porter=0
			a=d.pick(m,"keeper",j.pos,[],m.Rules.RIGHTS[id][0])
		var guard=d.people.get(j.guard)
		if not guard or guard.id in d.jobs or d.health(m,guard)<4:
			guard=d.pick(m,"guard",j.pos)
		if not a or not guard:
			j.reason="Ожидание CNT и SECR"
			continue
		j.guard=guard.id
		var goal=Vector2i.ZERO if j.out else p
		if not j.porter and d.arrived(a,j.pos) and d.arrived(guard,j.pos):
			j.porter=a.id
			j.loaded=true
		if j.porter and d.arrived(a,goal) and d.arrived(guard,goal):
			finish(m,id,j)
			continue
		j.reason="Доставка" if j.porter else "Сбор конвоя"
		for unit in [a,guard]:
			d.assign(unit,"delivery",goal if j.porter else j.pos,j.reason+" SCP-"+id,id)
			d.jobs[unit.id].convoy=true
			d.jobs[unit.id].slot=-10 if unit==a else 10

static func review(m):
	var s=m.s
	for id in s.orders.keys():
		if s.time>=s.orders[id].due:
			s.orders.erase(id)
			m.ops.log_event(m,"Полевой отдел • SCP-"+id+" направлен другому комплексу")
	for code in s.mandates.keys():
		var t=s.mandates[code]
		var p=m.locate(t.id)
		var safe=p!=m.NONE and not s.rooms[p].get("fault","") and t.id not in s.events and t.id not in s.shipments
		if code=="hold": t.progress=t.progress+1 if safe else 0
		var success=t.progress>=60 if code=="hold" else safe if code=="restore" else s.knowledge.get(t.id,0)>t.get("initial",0)
		if success or s.time>=t.due:
			s.mandates.erase(code)
			var excused=not success and (s.raiders or s.grid.used<s.grid.load)
			m.Ledger.trust(m,10 if success else 0 if excused else -12,t.reason)
			if success: m.Ledger.post(m,m.K.REWARD,"Директива",code)
	if not s.mandates and int(s.time)%180==0:
		for p in m.chambers:
			var r=s.rooms[p]
			if not r.scp or r.scp in s.shipments: continue
			if r.scp in s.events and m.counts.guard:
				s.mandates.restore={"id":r.scp,"due":s.time+120,"progress":0,"reason":"O5 • восстановить контроль"}
			elif s.study.get("id")==r.scp and s.study.stage in [2,3]:
				s.mandates.test={"id":r.scp,"due":s.time+180,"progress":0,"initial":s.knowledge.get(r.scp,0),"reason":"O5 • завершить исследование"}
			break
