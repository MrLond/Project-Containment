extends RefCounted

const NAMES=["Concrete","Reinforced Concrete","Armored","Advanced Containment"]
const COST=[0,1200,4800,15000]
const CAP=[100,175,300,500]
const SHIELDS={"acoustic":"Звукоизоляция","em":"Экранирование","bio":"Биоизоляция","cognitive":"Когнитивный экран","lock":"Автоблокировка","reality":"Стабилизатор"}
const SHIELD_COST=2800

static func draft(m,p,kind,width,height,source=null):
	var error=m.Infra.validate(m,p,kind,width,height,true,source)
	if error: return error
	var plans=m.s.plans
	if source!=null: plans.erase(source)
	plans[p]={"kind":kind,"width":width,"height":height,"area":m.Infra.volume(p,width,height),"cost":m.C.ROOMS[kind][1]*width*height}
	return ""

static func discard(m,p):
	m.s.plans.erase(p)

static func activate(m,positions):
	var issues=[]
	for p in positions:
		if p not in m.s.plans: continue
		var plan=m.s.plans[p]
		m.s.plans.erase(p)
		var error=m.build(p,plan.kind,plan.width,plan.height)
		if error:
			m.s.plans[p]=plan
			issues.append(str(p)+" "+error)
	return " • ".join(issues)

static func change(m,p,op):
	var s=m.s
	if not s.rooms.has(p) or p in s.projects: return "Уже ведутся работы"
	var r=s.rooms[p]
	if r.has("parent") or r.broken or m.blocked(p) or r.scp in s.events: return "Работы небезопасны"
	var price=0
	var area=[]
	match op:
		"extend":
			if r.get("width",1)>=8 or r.kind in ["gate","lift","stairs","entry","vault"]: return "Расширение недоступно"
			var q=p+Vector2i.LEFT*r.get("width",1) if p.x<0 else p+Vector2i.RIGHT*r.get("width",1)
			var error=m.Infra.validate(m,q,r.kind,1,r.get("height",1),true)
			if error: return error
			area=m.Infra.volume(q,1,r.get("height",1))
			price=m.C.ROOMS[r.kind][1]*area.size()
		"strength":
			if r.strength>=4: return "Предельная прочность"
			price=COST[r.strength]*r.get("width",1)
		_:
			if op not in SHIELDS or op in r.get("shields",[]): return "Недоступно"
			price=SHIELD_COST
	if not m.unlimited and price>s.cash: return "Не хватает средств"
	if m.unlimited: price=0
	m.Ledger.post(m,-price,"Модернизация",p)
	s.projects[p]={"kind":r.kind,"upgrade":true,"op":op,"cells":[p],"area":area,"price":price,"work":0.0,"duration":m.K.BUILD_TIME*maxi(1,area.size()),"status":"Ожидание инженера"}
	m.ops.dirty=true
	return ""

static func finish(m,p,job):
	var r=m.s.rooms[p]
	match job.get("op","tech"):
		"extend":
			var q=job.area[0]
			var err=m.check(q,r.kind,true)
			if err: return err
			var piece=m.room(r.kind)
			piece.parent=p
			m.s.rooms[q]=piece
			r.width=r.get("width",1)+1
			m.rebuild()
		"strength":
			r.strength+=1
			r.structure=CAP[r.strength-1]
		"tech": r.level+=1
		_:
			if not r.has("shields"): r.shields=[]
			r.shields.append(job.op)
	return ""
