extends "res://scripts/economy.gd"

signal notice(text)
signal restored
signal stepped
const Inc = preload("res://scripts/incidents.gd")
const Response = preload("res://scripts/response.gd")
const Work = preload("res://scripts/work.gd")
const Session = preload("res://scripts/session.gd")
const Raid = preload("res://scripts/raid.gd")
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
		account()
		Response.upkeep(self)
		if int(s.time) >= 75 and int(s.time)%30 == 15:
			Inc.check(self)
		if int(s.time)>=120 and int(s.time)%60==0:
			ops.Services.wear(self)
			Raid.attempt(self)
	Response.dispatch(self)
	Raid.tick(self)
	Inc.tick(self)
	Response.review_alarm(self)
	ops.tick(self)
	var assigned=s.tasks
	for a in s.people:
		if a.has("ride"):
			continue
		if (a.id not in assigned or not ops.execute(self,a)) and not Response.respond(self,a):
			Work.duty(self,a)
	lifts.tick(self)
	s.cash += (income-expense)*STEP/DAY
	s.stats.peak = maxf(s.stats.peak,s.cash)
	Session.tick(self)
	s.seed_state = rng.state
	stepped.emit()
