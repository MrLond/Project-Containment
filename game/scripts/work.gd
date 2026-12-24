extends RefCounted

static func travel(m, a, speed: float):
	if a.next != a.pos and (a.next not in m.links[a.pos] or (a.role != "mtf" and m.blocked(a.next) != m.blocked(a.pos))):
		a.next = a.pos
		a.progress = 0.0
	if a.next == a.pos:
		if a.pos == a.goal:
			return
		var q = m.step(a.pos,a.goal,a.role == "mtf")
		if q == m.NONE:
			a.goal = a.pos
			a.wait = 1.0
			return
		a.next = q
		if q.x != a.pos.x:
			a.facing = signi(q.x-a.pos.x)
	var fast = m.s.rooms[a.pos].level
	a.progress += m.STEP*speed*(1.0+0.12*(fast-1))
	if a.progress >= 1:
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
	if a.role == "mtf":
		a.goal = a.home
	elif a.pos != a.home:
		if a.pos in m.chambers and m.s.rooms[a.pos].scp and not m.blocked(a.pos) and m.s.rooms[a.pos].scp not in m.s.events:
			if not a.get("finished",false):
				a.working = true
				a.finished = true
				a.wait = 12.0
				return
		a.finished = false
		a.goal = a.home
	else:
		var n = m.chambers.size()
		var start = m.rng.randi_range(0,maxi(n-1,0))
		for i in n:
			var p = m.chambers[(start+i)%n]
			var id = m.s.rooms[p].scp
			if id and id not in m.s.events and not m.blocked(p) and m.step(a.pos,p) != m.NONE:
				a.goal = p
				if a.role != "d" or id == "871":
					break
