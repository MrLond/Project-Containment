extends RefCounted

# Atlas rows are deterministic variants. No visual state enters the save slot.
const SHEETS={
	"isd":preload("res://assets/staff_guard.png"),
	"raisa":preload("res://assets/staff_admin.png"),
	"science":preload("res://assets/staff_science.png"),
	"guard":preload("res://assets/staff_guard.png"),
	"rapid":preload("res://assets/staff_rapid.png"),
	"mtf":preload("res://assets/staff_mtf.png"),
	"engineer":preload("res://assets/staff_engineer.png"),
	"doctor":preload("res://assets/staff_doctor.png"),
	"d":preload("res://assets/staff_d.png"),
	"admin":preload("res://assets/staff_admin.png"),
	"service":preload("res://assets/staff_service.png"),
	"keeper":preload("res://assets/staff_keeper.png"),
	"raid":preload("res://assets/staff_raid.png"),
}
const NEEDS={"fatigue":86,"hunger":80,"stress":92,"hygiene":56}
const SEATED=["office","canteen","lounge"]
static func region(id,frame):
	return Rect2((frame%70)*52,((id*5%8)*2+int(frame/70.0))*52,52,52)

static func portrait(role,id):
	var icon=AtlasTexture.new()
	icon.atlas=SHEETS[role]
	icon.region=Rect2(region(id,0).position+Vector2(12,0),Vector2(28,32))
	return icon

static func station(a,room,job):
	var kind=room.kind
	var task=job.get("type","")
	if task=="repair": return -48
	if task=="project": return 48 if job.target.x>a.pos.x else -48
	if task=="care": return -10
	if task=="patient": return -29
	if kind=="dorm": return -29 if a.id%2 else 29
	if kind in SEATED: return -29 if a.id%2 else 29
	if a.role in ["guard","rapid","mtf"]: return -48 if a.id%2 else 48
	if kind in ["lab","testlab"]: return 10 if room.level==1 else 29
	if kind=="shop": return -29
	if kind=="control": return 10
	if room.scp=="500": return 10
	if a.role=="d": return 10
	return -29 if a.id%2 else 29

static func activity(m,a,j):
	var task=j.get("type","")
	if task=="test" and m.s.study:
		if m.s.study.stage in [2,3] and a.working and m.s.rooms[a.pos].kind=="control": return 62
		if m.s.study.stage in [0,4,6] and a.role=="science": return 74
		if m.s.study.stage in [2,3] and a.working:
			return 56 if a.role!="doctor" else 98
	if task=="patient" and m.s.rooms[a.pos].kind in ["clinic","ward","quarantine"]: return 86
	if task in ["rescue","care"] and a.role=="doctor": return 98 if a.working else 134
	if not a.working: return 0
	if task=="needs": return NEEDS.get(j.target,56)
	if a.role=="engineer": return 68
	if a.role=="admin": return 62
	if a.role=="guard": return 0
	return 56

static func frame(p,t,alpha,id):
	if p.hit>t: return 122+clampi(int((t-p.hit+0.32)*18),0,5)
	if p.mode==40: return 110+clampi(int((t-p.since)*24),0,5)
	if p.turn>t: return 116+clampi(int((t-p.turn+0.10)*60),0,5)
	if p.cycles>0:
		var step=roundi((p.phase+p.cycles*alpha)*12)%12
		return (44 if p.limp else 32 if p.running else 20 if p.cycles>0.48 else 8)+step
	if p.mode==41: return 108+int(t*10)%2 if p.shot_until>t else 104+int(t*4+id)%4
	if p.act: return p.act+int((t+id*0.37)*(2 if p.act==86 else 7))%6
	return int(t*3.5+id*1.7)%8
