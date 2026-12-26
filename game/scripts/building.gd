extends "res://scripts/network.gd"

func room(kind, zone = 0):
	s.uid += 1
	return {"id":s.uid,"kind":kind,"zone":zone,"level":1,"broken":false,"wear":0,"service":s.time,"scp":""}

func check(p: Vector2i, kind: String,free=false) -> String:
	if p.y < top_floor:
		return "На поверхности проходит дорога к входу"
	if kind not in C.ROOMS or kind == "entry" or absi(p.x)>LIMIT.x or p.y>bottom_floor:
		return "За пределами площадки"
	if p in s.rooms or p in upper:
		return "Клетка занята"
	if not free and not unlimited and s.cash < C.ROOMS[kind][1]:
		return "Не хватает средств"
	var adj = neighbors(p,kind)
	if not adj:
		return "Нужен сосед сбоку или пара лифтов"
	if kind=="lift" and p+Vector2i.UP in adj and p+Vector2i.DOWN in adj:
		if lifts.busy(self,p+Vector2i.UP) or lifts.busy(self,p+Vector2i.DOWN):
			return "Дождитесь остановки лифта"
	var zone = 0
	for q in adj:
		var r = s.rooms[q]
		if blocked(q):
			return "Сначала откройте зону"
		if s.get("v2",false): continue
		if sector(r.kind) != sector(kind) and not "gate" in [kind,r.kind]:
			return "На границе зоны нужен шлюз"
		if r.zone and sector(kind) != "admin":
			if zone and zone != r.zone:
				return "Между зонами поставьте шлюз"
			zone = r.zone
	return ""

func build(p, kind, width=1,height=1) -> String:
	if s.get("core",false):
		return Infra.queue(self,p,kind,width,false,height)
	return install(p,kind)

func install(p,kind) -> String:
	var error = check(p,kind)
	if error:
		return error
	var r = room(kind)
	if sector(kind) != "admin":
		r.zone = r.id
		for q in neighbors(p,kind):
			if sector(s.rooms[q].kind) == sector(kind):
				r.zone = s.rooms[q].zone
	s.rooms[p] = r
	s.cash -= 0 if unlimited else C.ROOMS[kind][1]
	rebuild()
	return ""

func cost(r) -> int:
	return int(C.ROOMS[r.kind][1]*r.get("width",1)*r.level*0.5)

func upgrade(p) -> String:
	var r = s.rooms[p]
	if r.level >= 3 or r.kind == "entry" or r.broken:
		return "Улучшение недоступно"
	if s.get("core",false):
		return Infra.queue(self,p,r.kind,1,true)
	if cost(r)>s.cash:
		return "Не хватает средств"
	s.cash -= cost(r)
	r.level += 1
	return ""

func demolish(p) -> String:
	if p not in s.rooms: return "Выберите основание"
	if s.get("shipments",{}).values().any(func(j):return j.home==p or j.pos==p): return "Модуль занят поставкой"
	if p==s.get("study",{}).get("parcel"): return "Дождитесь возврата предмета"
	for b in s.get("bodies",{}).values():
		if b.pos==p: return "Дождитесь вывоза погибших"
	var r = s.rooms[p]
	if r.has("parent"):
		var owner=s.rooms[r.parent]
		if absi(p.x-r.parent.x)!=owner.width-1 or owner.scp or r.parent in s.projects:
			return "Сначала освободите помещение и начните с края"
	for job in s.get("projects",{}).values():
		if not job.upgrade and p in neighbors(job.cells[0],job.kind) and neighbors(job.cells[0],job.kind).size()==1:
			return "Отмените стройку за этим модулем"
	if p in s.get("projects",{}):
		return "Сначала отмените работы"
	if r.get("width",1)>1:
		return "Начните с внешнего края помещения"
	if r.kind=="lift" and lifts.busy(self,p):
		return "Дождитесь остановки лифта"
	if r.kind == "entry" or r.scp or blocked(p) or s.raiders or s.events:
		return "Снос запрещён для входа, объекта, блокады и ЧС"
	if r.kind == "control" and controls <= 1 and (s.locked or s.alert or s.siren):
		return "Снимите ограничения и тревогу"
	for a in s.people:
		if a.home == p:
			return "Сначала сократите штат"
	var seen = {Vector2i.ZERO:true}
	var todo = [Vector2i.ZERO]
	while todo:
		for q in links[todo.pop_back()]:
			if q != p and not seen.has(q):
				todo.append(q)
				seen[q] = true
	if seen.size() != cells.size()-1:
		return "Снос отрежет часть комплекса"
	if not s.get("v2",false) and r.zone and links[p].filter(func(q): return s.rooms[q].zone == r.zone).size() > 1:
		return "Начните с края зоны"
	for a in s.people:
		if a.pos == p or a.next == p or a.goal == p:
			if a.has("ride"):
				a.goal=a.home
				continue
			if a.pos == p:
				a.pos = links[p][0]
			a.next = a.pos
			a.goal = a.home
			a.progress = 0.0
	Ledger.post(self,C.ROOMS[r.kind][1]*C.REFUND,"Снос",p)
	if r.has("parent"):
		var root=s.rooms[r.parent]
		root.width-=1
	s.rooms.erase(p)
	rebuild()
	if s.get("core",false):
		self.ops.dirty=true
	return ""
