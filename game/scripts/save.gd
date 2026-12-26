extends RefCounted

const VERSION = 7
const CORE_SLOT="user://site-alpha.bin"

static func continue_game():
	var state=restore(CORE_SLOT)
	if state==null: state=restore("user://site-core-v2.bin")
	if state==null: state=restore("user://site-core-v1.bin")
	return state if state!=null else restore()

static func read(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f = FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length() < 40 or f.get_length() > 16000000:
		return null
	if f.get_32() not in [1,2,3,4,5,6,VERSION]:
		return null
	var digest = f.get_buffer(32)
	var data = f.get_buffer(f.get_length()-36)
	if digest != hash_bytes(data):
		return null
	var state = bytes_to_var(data)
	if not state is Dictionary or not state.get("rooms") is Dictionary or Vector2i.ZERO not in state.rooms:
		return null
	if state.get("v2",false) and not valid_site(state):
		return null
	return state

# A valid checksum alone can't detect duplicate entities or dangling cell references.
static func valid_site(s:Dictionary)->bool:
	for key in ["projects","plans","tasks","lifts","study","events","stock"]:
		if not s.get(key) is Dictionary: return false
	if not s.get("people") is Array: return false
	var ids={}
	var items={}
	for p in s.rooms:
		var r=s.rooms[p]
		if not p is Vector2i or not r is Dictionary or not r.has_all(["id","kind","scp"]) or r.id in ids: return false
		ids[r.id]=true
		if r.scp:
			if r.scp in items: return false
			items[r.scp]=true
		if r.has("parent") and (r.parent==p or r.parent not in s.rooms): return false
	if s.rooms[Vector2i.ZERO].kind!="entry": return false
	for a in s.people:
		if not a is Dictionary or not a.has_all(["id","role","pos","next"]) or a.id in ids: return false
		if a.pos not in s.rooms or a.next not in s.rooms: return false
		ids[a.id]=true
	if s.get("alpha",false):
		var seen={}
		for key in ["people","away","veterans"]:
			if not s.get(key) is Array: return false
			for a in s[key]:
				if not a is Dictionary or not a.has("id") or a.id in seen: return false
				seen[a.id]=true
		var passengers={}
		for car in s.lifts.values():
			for uid in car.riders:
				if uid in passengers or uid not in seen: return false
				passengers[uid]=true
		for a in s.people:
			if a.has("ride")!=(a.id in passengers): return false
		if s.study.get("carrying",false):
			if s.study.get("id") not in items: return false
			if s.study.get("porter",0) not in seen and s.study.get("parcel") not in s.rooms: return false
		if not s.get("campaign") or not s.get("ledger") is Array: return false
	for task in s.tasks.values():
		if not task is Dictionary or not task.has_all(["type","place"]): return false
	return true

static func hash_bytes(bytes):
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish()

static func restore(path = "user://site.bin"):
	var data = read(path)
	return data if data != null else read(path+".bak")

static func write(s, path = "user://site.bin") -> bool:
	path = ProjectSettings.globalize_path(path)
	var f = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f:
		return false
	var bytes = var_to_bytes(s)
	f.store_32(VERSION)
	f.store_buffer(hash_bytes(bytes))
	f.store_buffer(bytes)
	f.close()
	if read(path+".tmp") == null:
		return false
	if read(path) != null and DirAccess.rename_absolute(path,path+".bak") != OK:
		return false
	return DirAccess.rename_absolute(path+".tmp",path) == OK
