extends RefCounted

const STEP := 0.1
const DAY := 60.0
const LIMIT := Vector2i(16, 10)
var s: Dictionary
var carry := 0.0

func _init():
	reset()

func reset():
	carry = 0
	s = {"speed":1, "time":0.0, "cash":50000.0, "rooms":{Vector2i.ZERO:{"kind":"entry"}}}

func day() -> int:
	return 1 + floori(s.time / DAY)

func advance(delta: float):
	carry += delta * s.speed
	while carry + 0.000001 >= STEP:
		carry -= STEP
		tick()

func tick():
	s.time = snappedf(s.time + STEP, STEP)
