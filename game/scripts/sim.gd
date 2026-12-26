extends "res://scripts/economy.gd"

signal notice(text)
signal restored
signal stepped
const Inc = preload("res://scripts/incidents.gd")
const Response = preload("res://scripts/response.gd")
const Work = preload("res://scripts/work.gd")
const Session = preload("res://scripts/session.gd")
const Raid = preload("res://scripts/raid.gd")
const Containment=preload("res://scripts/containment.gd")
const Foundation=preload("res://scripts/foundation.gd")
const K=preload("res://data/core.gd")
const Roster=preload("res://scripts/roster.gd")
var ops=preload("res://scripts/dispatch.gd").new()
const STEP := 0.1
const DAY := 60.0
var carry := 0.0
var rng := RandomNumberGenerator.new()

func _init():
	reset()

func reset():
	rng.randomize()
	s = {"speed":1,"time":0.0,"cash":float(C.START),"uid":0,"rooms":{},"people":[],"locked":{},
		"events":{},"raiders":[],"escaped":false,"stolen":{},"alert":false,"siren":false,"eta":0.0,"stay":0.0,
		"stats":{"peak":C.START,"acquired":0,"breaches":0,"deaths":0,"defended":0},
		"debt":0.0,"loss":0.0,"end":"","training":[0,0,0],"seed_state":rng.state,"log":[]}
	s.rooms[Vector2i.ZERO] = room("entry")
	restore(s)
	build(Vector2i(-1,0),"post")
	build(Vector2i(1,0),"gate")
	staff("guard")
	s.cash = float(C.START)
	account()

func restore(state):
	unlimited=false
	s = state
	rng.state = s.seed_state
	carry = 0
	rebuild()
	var rate = s.get("rate",[])
	account()
	# Payroll is sampled once per second. Keep the current sample across a load.
	if rate.size()==4:
		s.rate = rate
		income = rate[0]
		expense = rate[1]
		research = rate[2]
		wages = rate[3]
	ops.init(self)
	restored.emit()

func start_site():
	reset()
	s.cash=100000
	for kind in ["lab","shop","generator","dorm","canteen","control"]:
		build(Vector2i(1-cells.size(),0),kind)
	build(Vector2i(2,0),"safe")
	build(Vector2i(3,0),"gate")
	staff("engineer")
	staff("science")
	acquire("500")
	s.cash=float(C.START)
	enable_core()
	s.people.back().clearance=4
	restored.emit()

func start_foundation(number=-1,mode="Standard",custom=[],pool=Rules.POOL):
	Campaign.begin(self,randi() if number<0 else number,mode,custom,pool)

func start_preview():
	reset()
	s.v2=true
	unlimited=true
	for row in [[-2,0,"office"],[-3,0,"stairs"],[-4,0,"hall"],[-5,0,"warehouse"],[2,0,"lift"],[3,0,"hall"],[4,0,"engineering"],[5,0,"shop"],[-3,1,"stairs"],[-2,1,"dorm"],[-1,1,"canteen"],[0,1,"janitor"],[1,1,"generator"],[2,1,"lift"]]:
		var issue=install(Vector2i(row[0],row[1]),row[2])
		if issue: push_error(issue)
	account()
	for role in ["engineer","admin","service"]:
		var issue=staff(role)
		if issue: push_error(issue)
	unlimited=false
	s.cash=float(C.START)
	enable_core()
	rebuild()
	restored.emit()

func start_overhaul():
	start_site()
	s.rooms[Vector2i(2,0)].kind="vault"
	s.v2=true
	rebuild()
	account()
	restored.emit()

func enable_core():
	var legacy=not s.has("core")
	s.merge({"core":true,"hot":{},"candidate":s.uid,"science":0,"projects":{},"trust":K.TRUST,"orders":{},"knowledge":{},"recovery":0.0})
	if s.alarm_mode in ["breach","raid"]:
		Response.set_alarm(self,"")
	for e in s.events.values():
		e.merge({"cause":"Прежний инцидент"})
	for a in s.people:
		if legacy and a.role=="science":
			a.clearance=4
		if a.role=="mtf" and not a.temp:
			a.role="rapid"
			a.hp=minf(a.hp,C.STAFF.rapid[4])
		a.merge(Roster.profile(self,a.role,a.id))
	if legacy and not counts.get("engineer",0):
		var engineer=agent("engineer",Vector2i.ZERO)
		engineer.approach=K.INTAKE
		s.people.append(engineer)
	ops.init(self)
	Infra.power(self)
	if not s.get("alpha",false): Foundation.issue(self)
	account()

func day() -> int:
	return 1 + floori(s.time / DAY)

func advance(delta: float):
	if s.end or s.speed == 0:
		return
	carry += delta*s.speed
	while carry+0.000001 >= STEP and not s.end:
		carry -= STEP
		tick()

func tick():
	s.time = snappedf(s.time+STEP, STEP)
	if roundi(s.time*10)%10 == 0:
		if s.get("core",false):
			Roster.vitals(self)
			if s.get("v2",false):
				if s.get("alpha",false): People.update(self)
				HR.update(self)
				Logistics.tick(self)
				ops.Custody.update(self)
				Intel.update(self)
				if int(s.time)%3==0: sample_wait()
				Relations.update(self)
			Infra.power(self)
			if s.get("alpha",false): Transfers.review(self)
			else: Foundation.orders(self)
			Containment.check(self)
		account()
		Response.upkeep(self)
		if not s.get("core",false) and int(s.time) >= 75 and int(s.time)%30 == 15:
			Inc.check(self)
		if int(s.time)>=120 and int(s.time)%60==0:
			ops.Services.wear(self)
			if not s.get("v2",false) and (not s.get("core",false) or (s.stats.acquired>1 and rng.randf()<0.22)):
				Raid.attempt(self)
	Response.dispatch(self)
	Raid.tick(self)
	Inc.tick(self)
	if s.get("core",false):
		Containment.detect(self)
	else:
		Response.review_alarm(self)
	ops.tick(self)
	if s.get("v2",false): Access.tick(self)
	var assigned=s.tasks
	for a in s.people:
		if a.has("ride") or (s.get("core",false) and Roster.step(self,a)):
			continue
		if (a.id not in assigned or not ops.execute(self,a)) and not Response.respond(self,a):
			Work.duty(self,a)
	lifts.tick(self)
	if s.get("v2",false): ops.Medicine.tick(self,ops)
	if s.get("alpha",false):
		if roundi(s.time*10)%10==0: Ledger.settle(self)
	elif not unlimited:
		s.cash += (income-expense)*STEP/DAY
	s.stats.peak = maxf(s.stats.peak,s.cash)
	Session.tick(self)
	if s.get("core",false) and roundi(s.time*10)%10==0:
		Foundation.review(self)
	s.seed_state = rng.state
	stepped.emit()
