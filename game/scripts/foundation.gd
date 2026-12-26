extends RefCounted
const K=preload("res://data/core.gd")
const FINDINGS={"500":["Условия хранения","Учёт выдачи"],"914":["Режимы обработки","Защита от перегрузки"],"012":["Опасность прямого обзора","Безопасный ИК-контроль"],"018":["Ускорение после удара","Поглощение импульса"],"871":["Суточное удвоение","Порядок замещения"]}

static func issue(m):
	for id in m.C.OBJECTS:
		if id in m.s.get("credited",{}): continue
		if m.locate(id)==m.NONE and id not in m.s.orders:
			m.s.orders[id]={"field":id in ["012","871"],"mandatory":id=="018","due":m.s.time+K.DEADLINE,"accepted":false,"late":false,"status":"Ожидает решения"}

static func accept(m,id):
	if id in m.s.get("deals",{}): return "Уже заказано MC&D"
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
			s.trust=mini(100,s.trust+K.TRUST_COST.order)
			s.orders.erase(id)
			m.ops.log_event(m,"Принят SCP-"+id)
		elif order.mandatory and not order.late and s.time>=order.due:
			order.late=true
			s.trust=maxi(0,s.trust-K.TRUST_COST.late)
			m.ops.log_event(m,"Срок распоряжения SCP-"+id+" истёк • доверие −10")

static func suitable(m,r,id):
	var req=K.SUPPLY[id]
	if m.s.get("v2",false):
		var design=m.Site.DESIGN[id]
		return r.kind==design[1] and r.get("width",1)>=design[2] and r.get("height",1)>=design[3] and r.strength>=design[4] and (not design[5] or design[5] in r.get("shields",[])) and (not req[3] or r.get("powered",true))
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
	if s.get("alpha",false):
		var fact=m.Discovery.FACTS[t.id][s.knowledge.get(t.id,0)]
		if fact not in s.facts: s.facts[fact]={"source":t.id,"time":s.time}
		m.Ledger.post(m,K.BONUS,"Результат",fact)
	else:
		s.science+=value
		s.cash+=K.BONUS
	s.knowledge[t.id]=s.knowledge.get(t.id,0)+1
	for uid in t.members:
		if uid in d.people:
			var a=d.people[uid]
			if s.get("alpha",false):
				m.People.award(m,a,18,"Опыт")
				m.People.register(s,a,"Исследование SCP-"+t.id)
			a.expertise[t.id]=a.expertise.get(t.id,0)+1
	d.log_event(m,"Открыто • "+FINDINGS[t.id][s.knowledge[t.id]-1])

static func review(m):
	var s=m.s
	var ruined=0
	var damaged=0
	var held=0
	for r in s.rooms.values():
		ruined+=int(r.wear==3)
		damaged+=int(r.broken)
		held+=int(r.scp!="" and not r.get("fault","") and r.scp not in s.events and r.scp not in s.stolen)
	if ruined==m.cells.size() and not s.get("alpha",false):
		s.end="Комплекс уничтожен"
	if int(s.time)%60==0:
		if held>0 and not s.events and not damaged and not s.alert:
			m.Ledger.trust(m,1,"Штатное содержание")
		if not m.unlimited and s.debt>=60:
			m.Ledger.trust(m,-6,"Дефицит")
	if s.events and int(s.time)%15==0:
		for e in s.events.values():
			if e.age>=30:
				m.Ledger.trust(m,-4,"Затяжное нарушение")
	var crisis=damaged>=3 or s.loss>=45 or (not m.unlimited and s.debt>=60)
	if s.recovery>0:
		if not damaged and not s.events and s.cash>=0 and held:
			s.recovery=0
			m.Ledger.trust(m,8,"Восстановление")
			m.ops.log_event(m,"План восстановления выполнен • доверие +8")
		elif s.time>=s.recovery:
			s.recovery=0
			m.Ledger.trust(m,-K.PENALTY,"Срыв восстановления")
			m.ops.log_event(m,"План восстановления сорван")
	elif crisis and s.time>=s.get("next_aid",0):
		m.Ledger.post(m,K.GRANT*(s.rules[4]/100.0 if s.get("alpha",false) else 1.0),"Экстренная поддержка")
		s.recovery=s.time+K.RECOVERY
		s.next_aid=s.time+K.RECOVERY*2
		m.Inc.log_event(m,"Резерв Фонда +$%d • план восстановления в финансах"%K.GRANT)
		if s.speed>1:
			s.speed=1
	if s.get("alpha",false):
		if s.trust<15 and not s.warning:
			s.warning=s.time+m.Rules.REVIEW
			m.ops.log_event(m,"O5 • верните доверие до 15 за %d с"%m.Rules.REVIEW)
		if s.trust>=15: s.warning=0.0
		if s.warning and s.time>=s.warning: s.end="O5 • директор отстранён после срока исправления"
	elif s.trust<=0:
		s.end="Директор отстранён • доверие исчерпано"
	if s.end:
		s.speed=0

static func dashboard(m):
	var s=m.s
	var g=s.grid
	var text="Доверие %d / 100   •   Наука %d\nНагрузка %d / %d кВт   •   резерв %d %s"%[s.trust,s.science,g.load,g.main,g.reserve,"включён" if g.backup else ""]
	if g.used<g.load:
		text+="\nНе запитано %d кВт"%(g.load-g.used)
	if s.recovery>0:
		text+="\nЗа %d с устраните поломки и ЧС, погасите долг, обеспечьте содержание SCP"%ceili(s.recovery-s.time)
	return text
