extends RefCounted
const O=preload("res://data/operations.gd")

static func score(m):
	var w=O.SCORE
	var s=m.s
	var n=w.base+s.get("completed",0)*w.success-s.get("failed",0)*w.failed
	n-=s.stats.deaths*w.deaths-s.audit.get("Эксперимент",0)*w.sanctioned
	n-=s.violations*w.violations+s.escapes*w.escape+s.stats.breaches*w.breach
	for r in s.rooms.values():
		n-=r.wear*w.wear
	return clampi(n+signi(int(m.income-m.expense))*w.profit,0,100)

static func agent(m,id):
	for a in m.s.people:
		if a.id!=id:
			continue
		var j=m.s.tasks.get(id,{})
		var job="Патруль" if a.role=="guard" else "Дежурство"
		if a.role in ["guard","rapid","mtf"] and (m.s.events or m.s.raiders):
			job="Реагирование"
		var target=m.s.rooms.get(a.goal,{}).get("id",0)
		var status=j.get("status","В пути" if a.progress else "На месте")
		if a.has("ride"):
			status="В кабине"
		elif a.has("waiting"):
			status="Ждёт лифт"
		var info=""
		if a.has("name"):
			info="%s  •  класс %s  /  допуск %d\nКвалификация %d   •   опыт %d\nУсталость %d   •   стресс %d   •   голод %d\n"%[a.name,a.class_id,a.clearance,a.qualification,a.experience,a.fatigue,a.stress,a.hunger]
			info+=a.specialty+"   /   смена %d\n"%(a.shift+1)
		if a.get("expertise",{}):
			for object_id in a.expertise:
				info+="SCP-%s  •  опытов %d\n"%[object_id,a.expertise[object_id]]
		return info+"%s  /  №%03d\n%s   %d / %d\n\n%s  •  %s\nЦель  №%03d\n%s"%[m.C.STAFF[a.role][0],id,m.ops.Medicine.state(m,a),ceili(a.hp),m.ops.maximum(m,a),j.get("label",job),status,target,j.get("reason","")]
	return "Сотрудник выбыл"

static func room(m,p):
	var r=m.s.rooms[p]
	var staff=[]
	var count=0
	for a in m.s.people:
		if a.hp<=0:
			continue
		if a.pos==p and not a.has("ride") and a.get("approach",0)<=0:
			count+=1
		if a.home==p or m.s.tasks.get(a.id,{}).get("place")==p:
			staff.append("№"+str(a.id))
	var problems=[]
	if m.ops.used.has("study"+str(p)):
		problems.append("Резерв исследования")
	if r.get("fault",""):
		problems.append(r.fault)
	if r.scp in m.s.events:
		problems.append(m.s.events[r.scp].get("cause","ЧС"))
	if r.wear:
		problems.append("Нужен инженер")
	if p in m.danger:
		problems.append("Угроза")
	if m.blocked(p):
		problems.append("Изоляция")
	if m.s.alert:
		problems.append(O.ALARMS[m.s.alarm_mode])
	var text="%s   /   %s\nВнутри %d   •   мест %d\nНазначены  %s"%[O.DEPTS[m.ops.sector(m,p)],O.WEAR[r.wear],count,m.capacity(r),", ".join(staff) if staff else "—"]
	if m.s.get("core",false):
		text+="\nРазмер %d   /   %d кВт   •   %s"%[r.get("width",1),r.get("draw",0),"В работе" if r.get("powered",true) else "Остановлено"]
	if r.kind=="lift":
		var car=m.s.lifts[m.lifts.shafts[p]]
		text+="\n%s  •  в кабине %d  •  ждут %d"%[m.lifts.LABELS[car.phase],car.riders.size(),car.queue.size()]
	if r.kind=="clinic":
		var beds=m.ops.used.get(p,0)
		var waiting=0
		for j in m.s.tasks.values():
			if j.label=="Ждёт помощи":
				waiting+=1
		text+="\nКойки %d / %d  •  ждут %d"%[beds,m.capacity(r),waiting]
	return text+"\n"+" · ".join(problems)

static func protocol(m,id):
	var c=O.PROTOCOLS[id]
	return ("Допуск %d"%m.K.CLEAR[id]+("   •   врач" if id=="871" else "")+"\n" if m.s.get("core",false) else "")+"SCP-%s   /   %d очк.\nУчёные %d   •   охрана %d   •   D %d\nЛаборатория + %s\n%s   •   %d с   •   риск %d%%"%[id,m.s.points.get(id,0),c[0],c[1],c[2],O.EQUIPMENT[c[3]],"Дистанционно" if c[4] else "В камере",c[6],roundi(c[9]*100)]

static func study(m):
	var s=m.s
	var t=s.study
	if not t:
		return ("Заявка SCP-"+s.priority if s.priority else "Протоколы")+"\n"+(O.ALARMS[s.alarm_mode] if s.alert else s.get("delay","Проверка условий"))+"\n"+(s.reports[0] if s.reports else "")
	if t.get("recall",false):
		return "Возврат SCP-%s  /  %s\n%s"%[t.id,("Курьер №%d"%t.porter) if t.porter else "Контейнер в модуле №%d"%s.rooms[t.parcel].id,t.reason]
	var crew=[]
	for uid in t.members:
		crew.append("№"+str(uid))
	if t.stage in [0,5]:
		var subject=m.ops.people.get(t.subject)
		var target=subject.home if subject else t.home if t.has("porter") else t.lab
		if target in s.rooms:
			crew.append("→ "+("блок D" if subject else "хранилище" if t.has("porter") else "лаб.")+" №"+str(s.rooms[target].id))
	return "%s   /   %.1f с\n%s\nУчастники  %s\n%s"%[O.STAGES[t.stage],t.elapsed,protocol(m,t.id),", ".join(crew),t.reason]

static func journal(m):
	var s=m.s
	var lines=["Оценка %d / 100"%score(m),"Успехи %d  •  срывы %d"%[s.get("completed",0),s.get("failed",0)],"Побеги D %d  •  нарушения этики %d"%[s.escapes,s.violations]]
	for reason in s.audit:
		lines.append(reason+"   "+str(s.audit[reason]))
	lines.append("\nЖУРНАЛ СМЕНЫ")
	return "\n".join(lines+s.log)
