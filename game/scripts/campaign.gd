extends RefCounted
const A=preload("res://data/alpha.gd")

static func begin(m,number,mode,custom,pool):
	m.start_preview()
	var s=m.s
	m.rng.seed=number
	s.alpha=true
	s.campaign="07-%d"%number
	s.world_seed=number
	s.mode=mode
	s.rules=(custom if mode=="Custom" and custom.size()==5 else A.MODES[mode]).duplicate()
	s.merge({"era":1,"away":[],"veterans":[],"ledger":[],"chronicle":[],"records":{},"arrears":0.0,"evacuate":false,"sealed":false,"facts":{},"projects_done":{},"tech":[],"policy":0,"priorities":{},"requests":{},"shipments":{},"mandates":{},"convoys":[],"grants":{},"funded":{},"terms":{},"ethics":0,"review":0,"response_due":0.0,"warning":0.0,"backup_facts":{},"reports_due":0,"resigned":0,"trust_curve":[],"pay_due":0.0,"recruit_floor":8000,"min_rank":2})
	m.unlimited=true
	for row in A.EXTENSIONS:
		var err=m.install(Vector2i(row[0],row[1]),row[2])
		if err: push_error(err)
	m.Infra.power(m)
	m.account()
	for role in A.DUTY:
		var err=m.staff(role)
		if err: push_error(err)
	var roll={}
	for a in s.people:
		a.merge(m.Roster.profile(m,a.role,a.id),true)
		a.clearance=A.ACCESS[a.role][1]
		a.qualification=2
		a.shift=roll.get(a.role,0)%3
		roll[a.role]=a.shift+1
		m.People.register(s,a,"Начало службы")
	s.trust=s.rules[1]
	var cell=Vector2i(-11,0)
	var r=s.rooms[cell]
	r.shields=["cognitive"]
	var valid=[]
	for id in pool:
		if id not in A.POOL or id not in m.Site.DESIGN: continue
		if m.Foundation.suitable(m,r,id) and m.step(Vector2i.ZERO,cell)!=m.NONE and m.counts.keeper and m.counts.guard and s.grid.used==s.grid.load and s.beds>=s.residents:
			valid.append(id)
	if not valid: valid=["500"]
	var item=valid[m.rng.randi_range(0,valid.size()-1)]
	var error=m.acquire(item,cell)
	if error: push_error(error)
	s.orders.clear()
	s.credited[item]="placed"
	m.Transfers.init(m)
	s.candidate=s.uid+1
	s.stock={"food":22.0,"medical":14.0,"technical":24.0,"research":12.0}
	s.trust_curve.append([0.0,s.trust])
	m.unlimited=false
	s.cash=float(m.C.START)
	s.last_cash=s.cash
	s.last_trust=s.trust
	m.ops.init(m)
	m.account()
	s.seed_state=m.rng.state
	m.ops.log_event(m,"Назначение директора • SCP-"+item)
	m.restored.emit()

static func readiness(m):
	var rows=[]
	for category in A.ROLES:
		var rule=A.ROLES[category]
		var missing=[]
		for k in rule.slice(0,2):
			if not m.s.rooms.values().any(func(r):return r.kind==k and not r.broken and r.get("powered",true)):
				missing.append(m.C.ROOMS[k][0])
		if not m.s.people.any(func(a):return a.role==rule[2] and a.hp>0 and a.get("approach",0)<=0):
			missing.append(m.C.STAFF[rule[2]][0])
		rows.append(category+"  ·  "+("готово" if not missing else "нужны "+", ".join(missing)))
	return "\n".join(rows)
