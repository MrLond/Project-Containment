extends RefCounted

const Permits=preload("res://scripts/permits.gd")
const Discovery=preload("res://scripts/discovery.gd")
const Transfers=preload("res://scripts/transfers.gd")
const Ledger=preload("res://scripts/ledger.gd")
const Rules=preload("res://data/alpha.gd")
const People=preload("res://scripts/people.gd")
const Campaign=preload("res://scripts/campaign.gd")
const Perimeter=preload("res://scripts/perimeter.gd")
const Relations=preload("res://scripts/relations.gd")
const Intel=preload("res://scripts/intelligence.gd")
const Logistics=preload("res://scripts/logistics.gd")
const HR=preload("res://scripts/personnel.gd")
const Site=preload("res://data/site.gd")
const Planning=preload("res://scripts/planning.gd")
const Access=preload("res://scripts/access.gd")
const Infra=preload("res://scripts/infrastructure.gd")
const C = preload("res://data/config.gd")
const LIMIT := Vector2i(16, 10)
const NONE := Vector2i(99,99)
var lifts=preload("res://scripts/lifts.gd").new()
var unlimited=false
var s: Dictionary
var upper={}
var links := {}
var routes := {}
var has_alternatives=false
var lift_costs={}
var danger := {}
var cells := []
var chambers := []
var top_floor := 0
var bottom_floor := 20

func sector(kind: String) -> String:
	var name = kind.trim_suffix("_hall")
	return name if name in C.CLASSES else "admin"

var controls := 0

func neighbors(p, kind, skip = NONE) -> Array:
	var result = []
	for v in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var q = p+v
		if q != skip and q in s.rooms and (v.y == 0 or (kind in ["lift","stairs"] and s.rooms[q].kind == kind)):
			result.append(q)
	return result

func blocked(p) -> bool:
	return p in s.rooms and (s.locked.has(s.rooms[p].zone) or s.rooms[p].get("isolated",false))

func rebuild(topology_changed=true):
	links.clear()
	if topology_changed:
		routes.clear()
	cells = s.rooms.keys()
	upper.clear()
	for anchor in cells:
		var room_data=s.rooms[anchor]
		if room_data.get("height",1)>1:
			for q in Infra.volume(anchor,room_data.get("width",1),room_data.height):
				if q.y!=anchor.y: upper[q]=anchor
	lifts.rebuild(self)
	chambers.clear()
	controls = 0
	top_floor = 0
	for p in cells:
		# Older saves may contain rooms above the entrance.
		top_floor = mini(top_floor,p.y)
	bottom_floor = top_floor+LIMIT.y*2
	for p in cells:
		var r = s.rooms[p]
		links[p] = neighbors(p,r.kind)
		if (r.kind in C.CLASSES or r.kind=="vault") and not r.has("parent"):
			chambers.append(p)
		if r.kind == "control" and not r.broken and r.get("powered",true):
			controls += 1

	if s.get("v2",false) and topology_changed:
		s.merge({"plans":{},"surface":{}})
		Logistics.init(s)
		Intel.init(s)
		Relations.init(s)
		Access.sectors(self)

	if topology_changed:
		has_alternatives=s.get("v2",false) and not s.lifts.is_empty() and (s.lifts.size()>1 or cells.any(func(p): return s.rooms[p].kind=="stairs"))
		lift_costs.clear()
		if has_alternatives: sample_wait()

func capacity(r) -> int:
	return 0 if r.has("parent") else C.ROOMS[r.kind][3]*r.get("width",1)*(1 if r.kind in C.CLASSES else r.level)

# Coarse snapshots avoid re-planning at every floor while a car moves.
func sample_wait():
	if not has_alternatives: return
	var fresh={}
	for origin in s.lifts:
		var car=s.lifts[origin]
		var seats=maxi(1,capacity(s.rooms[origin]))
		var loads=floori(float(car.queue.size()+car.riders.size())/seats)
		var dispatch=1 if car.phase not in ["open","idle","exit"] else 0
		fresh[origin]=[roundi(car.y),mini(loads,4)*40+dispatch*10,8.0/(1+0.25*(s.rooms[origin].level-1))]
	if lift_costs!=fresh:
		routes.clear()
		lift_costs=fresh

func route_cost(q,p,toward):
	if not has_alternatives or p.y==q.y: return 10.0
	if s.rooms[q].kind=="stairs": return 18.0
	var cost=lift_costs[lifts.shafts[q]]
	# Charge pickup once for a multi-floor trip. Includes travel to caller.
	return cost[2]+(0.0 if toward.y!=p.y else 12.0+cost[1]+absf(q.y-cost[0])*cost[2])

# Reverse label-correcting search shared by all agents with the same destination.
func step(src, goal, special = false, safe=false):
	if goal not in links or src not in links:
		return NONE
	var key = Vector3i(goal.x,goal.y,int(special)+2*int(safe))
	if not routes.has(key):
		var tree = {goal:goal}
		var distances={goal:0.0}
		var queue = [goal]
		var i = 0
		while i < queue.size():
			var p = queue[i]
			i += 1
			for q in links[p]:
				if q.y!=p.y and s.rooms[p].kind=="lift" and (not s.rooms[p].get("powered",true) or not s.rooms[q].get("powered",true)):
					continue
				if s.get("v2",false) and not special and (s.rooms[p].kind=="gate" and not Access.electronic(s.rooms[p]) or s.rooms[q].kind=="gate" and not Access.electronic(s.rooms[q])):
					continue
				if (not has_alternatives and tree.has(q)) or (safe and p in danger):
					continue
				if not special and blocked(q)!=blocked(p):
					continue
				if has_alternatives:
					var new_distance=distances[p]+route_cost(q,p,tree[p])
					if new_distance>=distances.get(q,INF): continue
					distances[q]=new_distance
				tree[q] = p
				queue.append(q)
		if routes.size() >= clampi(int(64000.0/cells.size()),96,256):
			routes.erase(routes.keys()[0])
		routes[key] = tree
	return routes[key].get(src,NONE)
