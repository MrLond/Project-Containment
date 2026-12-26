extends RefCounted

const VERSION = 6
const CORE_SLOT="user://site-core-v2.bin"

static func continue_game():
	var state=restore(CORE_SLOT)
	if state==null: state=restore("user://site-core-v1.bin")
	return state if state!=null else restore()

static func read(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f = FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length() < 40 or f.get_length() > 16000000:
		return null
	if f.get_32() not in [1,2,3,4,5,VERSION]:
		return null
	var digest = f.get_buffer(32)
	var data = f.get_buffer(f.get_length()-36)
	if digest != hash_bytes(data):
		return null
	var state = bytes_to_var(data)
	if not state is Dictionary or not state.get("rooms",{}).has(Vector2i.ZERO):
		return null
	return state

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
