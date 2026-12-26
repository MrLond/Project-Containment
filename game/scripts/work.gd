extends RefCounted

static func travel(m, a, speed: float,safe=false):
	if a.get("depth",0)>0: return
	if a.next != a.pos and ((safe and a.next in m.danger) or a.next not in m.links[a.pos] or (a.role != "mtf" and m.blocked(a.next) != m.blocked(a.pos))):
		a.next = a.pos
		a.progress = 0.0
	if a.next == a.pos:
		if a.pos == a.goal:
			return
		var q = m.step(a.pos,a.goal,a.role == "mtf",safe)
		if q == m.NONE:
			a.goal = a.pos
			a.wait = 1.0
			return
		if q.y!=a.pos.y and m.s.rooms[a.pos].kind=="lift":
			m.lifts.call_car(m,a,q,safe)
			return
		a.next = q
		if q.x != a.pos.x:
			a.facing = signi(q.x-a.pos.x)
	if a.get("specialty","")=="Логистика" and not safe:
		speed*=1.08
	if m.s.get("alpha",false) and not safe: speed*=0.9+a.get("fitness",50)/500.0
	var fast = m.s.rooms[a.pos].level
	a.progress += m.STEP*speed*(1.0+0.12*(fast-1))
	if a.progress >= 1:
		if a.pos.y!=a.next.y and a.has("fatigue") and m.s.get("v2",false):
			a.fatigue=minf(100,a.fatigue+2)
		a.pos = a.next
		a.progress = 0.0

static func duty(m,a):
	if a.pos != a.goal or a.next != a.pos:
		a.working = false
		travel(m,a,m.C.STAFF[a.role][5])
		return
	if a.wait > 0:
		a.wait -= m.STEP
		return
	a.working = false
	if a.role == "guard":
		a.wait = m.rng.randf_range(0.6,1.5)
		a.goal = m.cells[m.rng.randi_range(0,m.cells.size()-1)]
		if a.goal==a.pos or m.step(a.pos,a.goal)==m.NONE:
			a.goal=a.pos
			for q in m.links[a.pos]:
				if m.blocked(q)==m.blocked(a.pos):
					a.goal=q
					break
		return
	a.wait = m.rng.randf_range(0.7,2.4)
	a.goal=a.home
