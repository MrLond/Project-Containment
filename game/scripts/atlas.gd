extends RefCounted

const OBJECTS=["500","914","012","018","871"]
const ROOMS=["post","entry","gate","lab","control","lift","hall","barracks","block","safe","euclid","keter","safe_hall","euclid_hall","keter_hall","clinic","shop","shelter"]+OBJECTS
const SIZE=Vector2(140,77)
var frames={}

# Accept a strip of any width in modules, retaining one region per visible cell.
static func modules(sheet: Texture2D, start: Vector2i, count: int) -> Array:
	var result=[]
	for k in count:
		var texture=AtlasTexture.new()
		texture.atlas=sheet
		texture.region=Rect2(Vector2(start+Vector2i(k,0))*SIZE,SIZE)
		result.append(texture)
	return result

func _init():
	var sheet=load("res://assets/rooms.png")
	for i in ROOMS.size():
		frames[ROOMS[i]]=modules(sheet,Vector2i(i%2*4,floori(i/2.0)),4)
