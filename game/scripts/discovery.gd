extends RefCounted
const POLICIES=["Баланс","Аномалии","Технологии"]
const PRIORITIES=["Стоп","Низкий","Стандарт","Высокий","Критический"]
const FACTS={"500":["Условия хранения","Учёт выдачи"],"914":["Режимы обработки","Защита от перегрузки"],"012":["Опасность прямого обзора","Безопасный ИК-контроль"],"018":["Ускорение после удара","Поглощение импульса"],"871":["Суточное удвоение","Порядок замещения"]}
# name, project cost, seconds, qualification, equipment, predecessor, alternative facts, description
const TECH={
	"tools":["Сервисные комплекты",900,12,1,"lab","",[],"Ремонт быстрее на 20%"],
	"relay":["Резервные реле",1800,24,2,"testlab","tools",[],"Аккумуляторы дверей ×2"],
	"checks":["Контроль условий",3200,30,2,"testlab","relay",["Учёт выдачи","Безопасный ИК-контроль","Защита от перегрузки","Поглощение импульса","Порядок замещения"],"Дополнительно 8 с до нарушения"]}
static func need(s,key):
	var data=TECH[key]
	if data[5] and data[5] not in s.projects_done: return "Нужно • "+TECH[data[5]][0]
	if data[6] and not data[6].any(func(f):return f in s.facts): return "Нужно одно открытие • "+", ".join(data[6])
	return ""

static func queue(m,key):
	if key not in TECH or key in m.s.projects_done or m.s.tech.any(func(t):return t.key==key): return "Уже назначено"
	m.s.tech.append({"key":key,"paid":false,"work":0.0,"reason":"В очереди"})
	m.ops.dirty=true
	return ""

static func plan(m,d):
	var s=m.s
	if not s.tech or s.alert: return
	var t=s.tech[0]
	var data=TECH[t.key]
	t.reason=need(s,t.key)
	if t.reason: return
	t.reason="Нужно • "+m.C.ROOMS[data[4]][0]
	for p in d.facilities.get(data[4],[]):
		if d.used.get("study"+str(p),0) or s.rooms[p].wear or m.blocked(p): continue
		t.reason="Нужен свободный RSC • "+m.HR.RANKS[data[3]-1]
		for a in d.free.get("science",[]):
			if a.id in d.jobs or a.qualification<data[3] or not d.reachable(m,a.pos,p) or d.health(m,a)<4: continue
			if not t.paid:
				if not m.unlimited and s.cash<data[1]:
					t.reason="Не хватает средств"
					return
				if not m.unlimited: m.Ledger.post(m,-data[1],"Научный проект",t.key)
				t.paid=true
			d.assign(a,"tech",p,data[0],t.key)
			d.used["study"+str(p)]=1
			t.reason="RSC №%d • модуль №%d"%[a.id,s.rooms[p].id]
			return

static func perform(m,a,j):
	var s=m.s
	if not s.tech or j.target!=s.tech[0].key or s.alert or s.rooms[a.pos].broken or not s.rooms[a.pos].powered: return
	var t=s.tech[0]
	a.working=true
	t.work+=m.STEP*(0.6+a.intellect/125.0+m.Rules.TRAIT_GAIN*int("Любознательность" in a.traits))
	if t.work<TECH[t.key][2]: return
	s.projects_done[t.key]=s.time
	s.tech.pop_front()
	m.People.award(m,a,20,"Технология")
	m.ops.log_event(m,"Исследовано • "+TECH[t.key][0])
	m.ops.dirty=true
