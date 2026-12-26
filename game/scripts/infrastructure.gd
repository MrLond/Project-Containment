extends RefCounted
const K=preload("res://data/core.gd")

static func power(m):
	var s=m.s
	var main=0
	var reserve=0
	var demand=0
	var buckets=[[],[],[],[]]
	var changed=false
	var routing=false
	for p in m.cells:
		var r=s.rooms[p]
		var watts=K.POWER.get(r.kind,2)*r.get("width",1)
		if watts<0 and not r.broken and not r.has("parent"):
			var output=-watts*r.level
			if r.kind=="backup":
				reserve+=output
			else:
				main+=output
		r.draw=0 if r.has("parent") else maxi(0,watts)
		demand+=r.draw
		var rank=0 if r.scp or r.kind=="gate" else 1 if r.kind in ["control","clinic","shelter","lift","ward","quarantine"] else 2 if r.kind in ["lab","post","monitor","response"] else 3
		if s.get("v2",false) and rank and s.priority_power>0 and r.kind in [[],["clinic","ward","quarantine"],["lab","testlab","server"],["lift"]][s.priority_power]:
			rank=0
		buckets[rank].append(r)
	var supply=main+(reserve if demand>main else 0)
	var left=supply
	for bucket in buckets:
		for r in bucket:
			var online=r.draw<=left and not r.broken
			if r.has("parent"):
				continue
			if online:
				left-=r.draw
			if r.get("powered",true)!=online:
				changed=true
				routing=routing or r.kind in ["lift","gate"]
			r.powered=online
	for p in m.cells:
		var r=s.rooms[p]
		if r.has("parent"):
			r.powered=s.rooms[r.parent].powered and not r.broken
	s.grid={"main":main,"reserve":reserve,"load":demand,"used":supply-left,"backup":demand>main and reserve>0}
	if changed:
		m.rebuild(routing)
		m.ops.dirty=true

static func footprint(p,width):
	var cells=[]
	var direction=Vector2i.LEFT if p.x<0 else Vector2i.RIGHT
	for i in width:
		cells.append(p+i*direction)
	return cells

static func validate(m,p,kind,width,height=1,free=false,ignore=null):
	if m.s.get("v2",false) and kind=="control":
		for r in m.s.rooms.values()+m.s.plans.values()+m.s.projects.values():
			if r.kind=="control" and (ignore==null or r!=m.s.plans.get(ignore)): return "Центр управления уже существует"
	if width<1 or width>8 or height<1 or height>3:
		return "Недопустимые размеры"
	if not m.s.get("v2",false) and (width>3 or m.s.science<K.EXPAND[width-1]):
		return "Недостаточно научных достижений"
	if width>1 and kind in ["gate","lift","stairs","hall","safe_hall","euclid_hall","keter_hall"]:
		return "Только один модуль"
	if height>1 and kind not in m.C.CLASSES:
		return "Высота доступна только для камер"
	var err=m.check(p,kind,free)
	if err: return err
	if not free and not m.unlimited and m.s.cash<m.C.ROOMS[kind][1]*width*height:
		return "Не хватает средств"
	for q in volume(p,width,height):
		if q.y<m.top_floor or q in m.s.rooms or q in m.upper or absi(q.x)>m.LIMIT.x:
			return "Не хватает места"
		for key in m.s.get("plans",{}):
			if key!=ignore and q in m.s.plans[key].area: return "Зарезервировано чертежом"
		for j in m.s.projects.values():
			if q in j.get("area",j.cells):
				return "Уже запланировано"
		if q.y==p.y and q!=p and m.neighbors(q,kind):
			return "Оставьте свободный край для расширения"
	return ""

static func volume(p,width,height):
	var area=[]
	for i in height:
		area.append_array(footprint(p+Vector2i.UP*i,width))
	return area

static func queue(m,p,kind,width=1,upgrade=false,height=1):
	var s=m.s
	var price=roundi(m.C.ROOMS[kind][1]*width*height*(m.s.rules[3]/100.0 if m.s.get("alpha",false) else 1.0))
	if not upgrade:
		var error=validate(m,p,kind,width,height,s.get("alpha",false))
		if error: return error
	else:
		var r=s.rooms[p]
		if p in s.projects or r.level>=3 or r.broken or r.has("parent"):
			return "Модернизация недоступна"
		if r.scp and s.knowledge.get(r.scp,0)<r.level:
			return "Сначала завершите исследование SCP-"+r.scp
		price=m.cost(r)
	if m.unlimited: price=0
	if not m.unlimited and price>s.cash:
		return "Не хватает средств"
	if not m.counts.get("engineer",0):
		return "Нужен инженер"
	m.Ledger.post(m,-price,"Оснащение" if upgrade else "Стройка",p)
	s.projects[p]={"kind":kind,"cells":footprint(p,width),"height":height,"area":volume(p,width,height),"upgrade":upgrade,"price":price,"work":0.0,"duration":K.BUILD_TIME*width*height,"status":"Ожидание инженера"}
	m.ops.dirty=true
	return ""

static func cancel(m,p):
	if p in m.s.projects:
		m.Ledger.post(m,m.s.projects[p].price,"Отмена",p)
		m.s.projects.erase(p)
		m.ops.dirty=true

static func plan(m,d):
	for p in m.s.projects:
		var j=m.s.projects[p]
		if j.upgrade and (m.s.rooms[p].broken or m.s.rooms[p].scp in m.s.events):
			j.status="Ожидание безопасных условий"
			continue
		j.status="Тревога" if m.s.alert else "Нет доступного инженера или пути"
		if p.y in m.s.hot:
			j.status="Локальная тревога"
		if d.used.has("study"+str(p)):
			j.status="Идёт исследование"
		if m.s.alert or p.y in m.s.hot or p in d.unsafe or d.used.has("study"+str(p)):
			continue
		for point in ([p] if j.upgrade else m.neighbors(p,j.kind)):
			if m.blocked(point) or point in d.unsafe:
				continue
			var a=d.pick(m,"engineer",point)
			if a:
				d.assign(a,"project",point,"Модернизация" if j.upgrade else "Строительство",p)
				j.status="Инженер №%d"%a.id
				break

static func perform(m,a,j):
	var s=m.s
	var p=j.target
	if p not in s.projects or s.alert or a.pos!=j.place or a.pos not in m.links:
		return
	var order=s.projects[p]
	if not order.get("issued",false):
		if not m.Logistics.use(m,"technical",order.get("area",order.cells).size()+1 if order.upgrade else order.cells.size(),order):
			order.status=order.reason
			j.reason=order.reason
			return
		order.issued=true
	a.working=true
	order.work+=m.STEP*(m.HR.performance(m,a) if s.get("v2",false) else 1.0)*(1+0.12*(a.qualification-1)+0.15*int(a.specialty=="Оборудование")+minf(0.25,a.experience/800))
	if order.work<order.duration:
		return
	if order.upgrade:
		var issue=m.Planning.finish(m,p,order)
		if issue:
			order.status=issue
			return
	else:
		# The price was reserved at placement. Recheck boundaries before committing.
		var balance=s.cash
		s.cash=maxf(0,balance)+order.price
		var err=m.check(p,order.kind,s.get("alpha",false))
		if err:
			s.cash=balance
			order.status=err
			return
		for q in order.cells:
			if q!=p and m.neighbors(q,order.kind):
				s.cash=balance
				cancel(m,p)
				m.ops.log_event(m,"Изменились границы стройки • возврат средств")
				return
		s.cash+=m.C.ROOMS[order.kind][1]*order.cells.size()
		for q in order.cells:
			m.install(q,order.kind)
			if q!=p and order.kind!="vault":
				s.rooms[q].parent=p
		if order.kind!="vault":
			s.rooms[p].width=order.cells.size()
			s.rooms[p].height=order.get("height",1)
			m.rebuild()
		s.cash=balance
	m.People.award(m,a,12,"Стройка")
	s.built=s.get("built",0)+1
	m.ops.log_event(m,"Готово • "+m.C.ROOMS[order.kind][0])
	s.projects.erase(p)
	m.ops.dirty=true
	power(m)
	m.account()
