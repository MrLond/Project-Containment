extends RefCounted

const Raid = preload("res://scripts/raid.gd")

static func tick(m):
	var s = m.s
	if s.cash < 0:
		s.debt += m.STEP
	else:
		s.debt = 0.0
	var danger = 0.0
	for e in s.events.values():
		if e.age > 10:
			danger += 0.5 if e.id in ["500","914"] else 1.0
	s.loss = maxf(0,s.loss+m.STEP*(danger if danger else -0.3))
	if s.get("core",false):
		return
	if s.debt >= 120:
		s.end = "Два дня без финансирования"
	elif s.loss >= 120:
		s.end = "Критическая потеря контроля"
	if s.end:
		s.speed = 0
