extends RefCounted
const O=preload("res://data/operations.gd")
var people={}
var civilians=[]
var injured=[]
var free={}
var used={}
var unsafe={}
var jobs={}
var facilities={}
const Research=preload("res://scripts/research.gd")
const Security=preload("res://scripts/security.gd")
const Custody=preload("res://scripts/custody.gd")
const Medicine=preload("res://scripts/medicine.gd")
const Services=preload("res://scripts/services.gd")
var dirty=true
var roster_size=-1

func init(m):
	m.s.merge({"tasks":{},"alarm_mode":"alert" if m.s.alert else "","reports":[],"points":{},"study":{},"priority":"","auto":true,"audit":{},"escapes":0,"violations":0,"retry":0.0})
	# Retire fixed guard assignments and department alarms from older saves.
	m.s.erase("local")
	for uid in m.s.tasks.keys():
		if m.s.tasks[uid].type=="post":
			m.s.tasks.erase(uid)
	for r in m.s.rooms.values():
		r.erase("watch")
		r.merge({"wear":2 if r.broken else 0,"service":m.s.time})
	dirty=true
	facilities.clear()
	used.clear()
	unsafe.clear()
	m.danger={}
	people.clear()
	for a in m.s.people:
		people[a.id]=a
	for uid in m.s.tasks.keys():
		if uid not in people or m.s.tasks[uid].get("place") not in m.s.rooms:
			m.s.tasks.erase(uid)

func sector(m,p):
	var r=m.s.rooms[p]
	return r.get("dept","contain" if r.zone else O.TYPES.get(r.kind,"admin"))

func maximum(m,a):
	return m.C.STAFF[a.role][4]+(30*m.s.training[1] if a.role=="guard" else 0)

func health(m,a):
	var ratio=float(a.hp)/maximum(m,a)
	return 0 if ratio<=0 else 1 if ratio<=O.CRITICAL else 2 if ratio<=O.HEAVY else 3 if ratio<1 else 4

func log_event(m,text):
	if m.s.get("alpha",false):
		m.s.chronicle.append([m.s.time,m.s.era,text])
	m.s.log.push_front("Д%02d  /  "%m.day()+text)
	if m.s.log.size()>O.LOG_SIZE:
		m.s.log.pop_back()

func reachable(m,p,q):
	return q in m.links and q not in unsafe and m.step(p,q,false,true)!=m.NONE

func arrived(a,p):
	return a.pos==p and a.next==p and not a.has("ride")

func reserve(key,capacity=1):
	if used.get(key,0)>=capacity:
		return false
	used[key]=used.get(key,0)+1
	return true

func assign(a,kind,p,label,target=0,reason=""):
	if a.id in jobs and jobs[a.id].priority>=O.PRIORITY[kind]:
		return false
	jobs[a.id]={"type":kind,"priority":O.PRIORITY[kind],"role":a.role,"place":p,"label":label,"target":target,"reason":reason,"status":"На месте" if arrived(a,p) else "В пути"}
	return true

func pick(m,role,p,exclude=[],clearance=0):
	var result=null
	var best=INF
	for a in free.get(role,[]):
		if a.get("intake",false) or a.get("leaving",false) or a.get("clearance",4)<clearance or a.id in jobs or a.id in exclude or health(m,a)<(3 if role in ["engineer","doctor"] else 4):
			continue
		var d=a.pos.distance_squared_to(p)
		if d<best and reachable(m,a.pos,p):
			result=a
			best=d
	return result

func prepare(m):
	free.clear()
	civilians.clear()
	injured.clear()
	people.clear()
	used.clear()
	facilities.clear()
	jobs={}
	for a in m.s.people:
		if a.hp<=0:
			continue
		people[a.id]=a
		if a.get("approach",0)>0:
			assign(a,"arrival",Vector2i.ZERO,"Прибытие к КПП")
			continue
		if a.role not in ["guard","rapid","mtf"]:
			civilians.append(a)
		if a.hp<maximum(m,a):
			injured.append(a)
		if not free.has(a.role):
			free[a.role]=[]
		free[a.role].append(a)
	for p in m.cells:
		var r=m.s.rooms[p]
		if not r.broken and not r.has("parent") and r.get("powered",true) and p not in unsafe:
			if not facilities.has(r.kind):
				facilities[r.kind]=[]
			facilities[r.kind].append(p)

func tick(m):
	var risk={}
	for e in m.s.events.values():
		risk[e.home]=true
		risk[e.pos]=true
		for p in e.spread:
			risk[p]=true
	for a in m.s.raiders:
		if a.get("approach",0)<=0 and not a.has("ride"):
			risk[a.pos]=true
	if risk!=unsafe:
		unsafe=risk
		m.danger=risk
		# Danger affects only safe routes. Preserve patrol and response trees.
		for key in m.routes.keys():
			if key.z>=2:
				m.routes.erase(key)
		dirty=true
	if roundi(m.s.time*10)%10==1:
		Security.vitals(m,self)
	if m.s.study and not dirty:
		for uid in m.s.study.members:
			if uid not in people or people[uid].hp<=0 or people[uid].id!=uid:
				dirty=true
				break
	# No open reservations: retry deferred work once per second. Health,
	# commands and changing hazards invalidate the plan immediately.
	var interval=5 if m.s.tasks or m.s.study else 10
	if dirty or roster_size!=m.s.people.size() or roundi(m.s.time*10)%interval==1:
		roster_size=m.s.people.size()
		dirty=false
		prepare(m)
		plan(m)
		m.s.tasks=jobs

func plan(m):
	Security.plan(m,self)
	Services.patients(m,self)
	if m.s.get("alpha",false): m.People.shifts(m,self)
	if m.s.get("v2",false): m.Intel.detain(m,self)
	if m.s.get("alpha",false): m.Transfers.plan(m,self)
	var early=m.s.get("alpha",false) and not m.s.study and (m.s.policy==2 or m.s.policy==0 and int(m.s.time/30)%2==1)
	if early: m.Discovery.plan(m,self)
	Research.plan(m,self)
	if m.s.get("alpha",false) and not early: m.Discovery.plan(m,self)
	if m.s.get("core",false):
		m.Containment.daily(m,self)
		m.Containment.watch(m,self)
	Services.repairs(m,self)
	if m.s.get("v2",false): Medicine.plan(m,self)
	if m.s.get("core",false):
		m.Infra.plan(m,self)
		if m.s.get("v2",false): Custody.plan(m,self)
		m.Roster.plan(m,self)
	for a in civilians:
		if a.role in ["doctor","engineer"]:
			assign(a,"wait",a.home,"Дежурство",0,"Нет доступных заявок")
		if a.role in ["science","d"] and a.id not in jobs and a.pos not in unsafe:
			assign(a,"return",a.home,"Возврат" if a.pos!=a.home else "Ожидание",0,m.s.get("delay","Нет свободных заявок"))

func execute(m,a):
	if a.hp<=0:
		return false
	var j=m.s.tasks.get(a.id)
	if j==null:
		return false
	a.shot=maxf(0,a.shot-m.STEP)
	a.cool=maxf(0,a.cool-m.STEP)
	a.working=false
	a.wait=0
	a.goal=j.place if j.place in m.links else a.pos
	if a.goal in unsafe:
		j.reason="Угроза"
		return true
	if arrived(a,a.goal):
		if m.s.get("v2",false) and a.get("depth",0)<1:
			j.reason="Вход" if m.Access.permission(m,a,a.pos,j.type) else "Нет допуска или питания двери"
			j.status="Ожидание"
			return true
		Services.perform(m,self,a,j)
		if m.s.get("core",false):
			m.Roster.perform(m,self,a,j)
			if j.type=="tech": m.Discovery.perform(m,a,j)
			if j.type=="issue": Custody.equip(m,a)
			if j.type=="feeding":
				m.s.rooms[a.pos].fed=m.s.time
				a.returning=true
				dirty=true
			if j.type=="project":
				m.Infra.perform(m,a,j)
		if j.type=="test" and m.s.study:
			a.working=m.s.study.stage in [2,3,4] and a.role!="guard"
		j.status="На месте"
		return true
	if not reachable(m,a.pos,a.goal):
		j.reason="Маршрут заблокирован"
		j.status="Ожидание обхода"
		return true
	j.status="В пути"
	var speed=m.C.STAFF[a.role][5]
	if j.get("convoy",false):
		speed=O.CONVOY_SPEED
	if j.type in ["detain","care","patient","rescue","evac","escort"]:
		speed=O.CONVOY_SPEED
	m.Work.travel(m,a,speed,true)
	return true
