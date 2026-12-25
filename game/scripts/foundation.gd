extends RefCounted
const K=preload("res://data/core.gd")
const FINDINGS={"500":["Условия хранения","Учёт выдачи"],"914":["Режимы обработки","Защита от перегрузки"],"012":["Опасность прямого обзора","Безопасный ИК-контроль"],"018":["Ускорение после удара","Поглощение импульса"],"871":["Суточное удвоение","Порядок замещения"]}

static func issue(m):
	for id in m.C.OBJECTS:
		if m.locate(id)==m.NONE and id not in m.s.orders:
			m.s.orders[id]={"field":id in ["012","871"],"mandatory":id=="018","due":m.s.time+K.DEADLINE,"accepted":false,"late":false,"status":"Ожидает решения"}

static func accept(m,id):
	if id not in m.s.orders:
		return "Распоряжение закрыто"
	m.s.orders[id].accepted=true
	orders(m)
	return ""

static func orders(m):
	var s=m.s
	for id in s.orders.keys():
		var order=s.orders[id]
		if order.accepted and m.locate(id)==m.NONE:
			order.status=m.acquire(id)
		if m.locate(id)!=m.NONE:
			s.cash+=K.REWARD
			s.trust=mini(100,s.trust+3)
			s.orders.erase(id)
			m.ops.log_event(m,"Принят SCP-"+id)
		elif order.mandatory and not order.late and s.time>=order.due:
			order.late=true
			s.trust=maxi(0,s.trust-10)
			m.ops.log_event(m,"Срок распоряжения SCP-"+id+" истёк • доверие −10")

static func suitable(m,r,id):
	var req=K.SUPPLY[id]
	var good=r.kind==m.C.OBJECTS[id][0] or r.kind=="vault" and (id=="500" or id=="012" and r.level>=2)
	return good and r.get("width",1)>=req[1] and r.level>=req[2] and (not req[3] or r.get("powered",true))

static func findings(m,id):
	var n=m.s.knowledge.get(id,0)
	var lines=[]
	for i in FINDINGS[id].size():
		lines.append(FINDINGS[id][i] if i<n else "Свойство %d • не исследовано"%(i+1))
	return "\n".join(lines)

static func complete(m,d,t,value):
	var s=m.s
	s.science+=value
	s.cash+=K.BONUS
	s.knowledge[t.id]=s.knowledge.get(t.id,0)+1
	for uid in t.members:
		if uid in d.people:
			var a=d.people[uid]
			a.expertise[t.id]=a.expertise.get(t.id,0)+1
	d.log_event(m,"Открыто • "+FINDINGS[t.id][s.knowledge[t.id]-1])
