extends Control

const PX := 1.75
const TILE := Vector2(80,44)
const UNIT := TILE*PX
const SPRITES = preload("res://assets/people.png")
var art = preload("res://scripts/art.gd").new()
var sim
var debug_routes = false
var zoom := 2.45
var jobs := {}
var shutters := {}
var moving := {}
var busy := {}
var effects := 0
var occupied := {}
const STATIONS=[-48,-29,-10,10,29,48]

func repair(pos):
	if jobs.size()<5:
		jobs[pos]=sim.s.time+1.6

func reset_fx():
	jobs.clear()
	shutters.clear()

func sprite(role,id,frame,pos,facing=1):
	var region = Rect2(frame*26,(art.actors[role]*3+id%3)*26,26,26)
	var dst=Rect2(pos.round()-Vector2(12,25),Vector2(facing*26,26))
	draw_texture_rect_region(SPRITES,dst,region)

func landscape():
	var roof=sim.top_floor*77-38
	var span=(size*PX/zoom).max(Vector2(2450,0))
	draw_rect(Rect2(-span.x,roof-260-span.y,2*span.x,span.y),Color("26333e"))
	draw_rect(Rect2(-span.x,roof+1694,2*span.x,span.y),Color("1b181b"))
	for i in 2:
		var x=(i-1)*2450
		if span.x>4900:
			# Mirror the outer edge only when the whole map fits onscreen.
			var edge=-4900 if i==0 else 2450
			draw_texture_rect(art.terrain[i],Rect2(edge,roof,-2450,1694),false)
			draw_texture_rect(art.sky[i],Rect2(edge,roof-260,-2450,260),false)
		draw_texture(art.terrain[i],Vector2(x,roof))
		draw_texture(art.sky[i],Vector2(x,roof-260))
	if sim.s.raiders or sim.s.alert:
		var beacon=Color("ff6433") if int(sim.s.time*4)%2 else Color("692218")
		draw_rect(Rect2(-24,roof-79,48,3),beacon)
	for enemy in sim.s.raiders:
		if enemy.get("approach",0)>0:
			var foot=Vector2(-enemy.approach*28*PX,roof-31).round()
			draw_rect(Rect2(foot-Vector2(9,1),Vector2(18,2)),Color("191b19"))
			sprite("raid",enemy.id,6+int(sim.s.time*9+enemy.id)%4,foot)
			draw_rect(Rect2(foot-Vector2(3,30),Vector2(6,2)),Color("ff693b"))
			draw_rect(Rect2(foot-Vector2(1,28),Vector2(2,2)),Color("ff693b"))

func frame_for(a):
	var t=sim.s.time
	var alert=sim.s.alert or sim.s.events or sim.s.raiders
	var armed=a.role in ["guard","mtf","raid"]
	if a.shot>0:
		return 14
	if a.progress>0:
		var rush=alert and (armed or a.goal==a.home)
		return (6 if rush else 2)+int(t*(10 if rush else 6)+a.id)%4
	if a.working:
		return (12 if a.role=="science" else 10)+int(t*4)%2
	if armed and alert:
		return 15
	if a.role=="science" and a.pos==a.home and a.wait>0 and a.pos==a.goal:
		return 10+int(t*3)%2
	return 1 if int(t*2+a.id)%9==0 else 0

func station(p,preferred):
	# A presentation-only seat for idle agents. Preserve the walking path.
	var mask=occupied.get(p,0)
	if mask==63:
		return preferred
	var nearest=-1
	var distance=INF
	for i in STATIONS.size():
		if mask & (1<<i):
			continue
		var gap=abs(STATIONS[i]-preferred)
		if gap<distance:
			distance=gap
			nearest=i
	occupied[p]=mask | (1<<nearest)
	return STATIONS[nearest]

func actor(a):
	var vertical=a.pos.x==a.next.x and a.pos!=a.next
	var offset=(a.id*17)%65-32
	var pos=Vector2(a.pos).lerp(Vector2(a.next),a.progress)*UNIT
	if vertical:
		offset=0
	elif a.working and a.pos!=a.home and a.progress==0 and a.role in ["science","d"]:
		offset=-34 if a.role=="science" else 31
	elif a.pos==a.home and a.role=="science" and a.progress==0 and a.wait>0:
		offset=10
	if a.progress==0 and not vertical:
		offset=station(a.pos,offset)
	pos+=Vector2(offset,26)
	pos=pos.round()
	var direction=1 if (a.role=="science" and a.pos==a.home and a.progress==0) else a.facing
	if a.working and a.pos!=a.home and a.progress==0 and a.role in ["science","d"]:
		direction=1 if offset<0 else -1
	if zoom>=1.15:
		draw_rect(Rect2(pos-Vector2(7,1),Vector2(15,2)),Color("1214139e"))
	var frame=frame_for(a)
	if a.role=="science" and a.pos==a.home and frame in [10,11] and offset!=10:
		frame=0
	sprite(a.role,a.id,frame,pos,direction)
	if a.shot>0:
		var tip=pos+Vector2(14*direction,-15)
		draw_line(tip,tip+Vector2(8*direction,-1),Color("ffb14d"),3)
		draw_line(tip,tip+Vector2(5*direction,0),Color("fff8bf"),1)
		draw_line(tip,tip+Vector2(4*direction,3),Color("ffc35e"),1)
	if a.get("loot",""):
		item(a.loot,pos-Vector2(0,26))
	var max_hp=sim.C.STAFF[a.role][4]+(30*sim.s.training[1] if a.role=="guard" else 0) if a.role!="raid" else 42+mini(32,sim.day()*2)
	if a.hp < max_hp:
		draw_rect(Rect2(pos-Vector2(8,28),Vector2(16,2)),Color("652c28"))
		draw_rect(Rect2(pos-Vector2(8,28),Vector2(16*maxf(0,a.hp/max_hp),2)),Color("aec279"))
	elif zoom>=4.0 and a.role=="d":
		draw_string(ThemeDB.fallback_font,pos-Vector2(10,26),"D-%03d"%a.id,0,-1,6,Color("ffe2aa"))
	if debug_routes:
		var p = a.pos
		for i in 32:
			if p == a.goal:
				break
			var q=sim.step(p,a.goal,a.role=="mtf")
			if q==sim.NONE:
				break
			draw_line(Vector2(p)*UNIT,Vector2(q)*UNIT,Color("d9c46f"),1)
			p=q

func item(id,foot):
	var index=art.OBJECTS.find(id)
	if index>=0:
		draw_texture_rect_region(art.details,Rect2(foot.round()-Vector2(12,20),Vector2(24,20)),Rect2(70+index*25,22,24,20))

func machine(base,id,active,missing):
	if id=="914":
		var frame=int(sim.s.time*9)%4 if active else 0
		for i in 2:
			var offset=frame if i==0 else (4-frame)%4
			draw_texture_rect_region(art.details,Rect2(base+Vector2(47+25*i,24),Vector2(19,19)),Rect2(70+20*offset,0,19,19))
		if active:
			draw_rect(Rect2(base+Vector2(69,22+frame),Vector2(3,5)),Color("f7c77b"))
	elif id=="500":
		if not missing:
			item(id,base+Vector2(58,45))
		else:
			draw_rect(Rect2(base+Vector2(47,32),Vector2(20,12)),Color("481f18"))
			draw_line(base+Vector2(49,33),base+Vector2(64,41),Color("ceab64"),2)
	elif id=="018" and not active:
		item(id,base+Vector2(65,44))
	elif id=="871":
		item(id,base+Vector2(70,42))
	elif id=="012" and active:
		item(id,base+Vector2(70,44))
		for i in 3:
			var x=60+i*9
			draw_rect(Rect2(base+Vector2(x,47),Vector2(1,4+int(sim.s.time*7+i*2)%9)),Color("a7402f"))

func sealed(p,origin):
	var closed=false
	for q in sim.links[p]:
		if sim.blocked(q):
			closed=true
	var state=shutters.get(p,[false,-1.0])
	if closed!=state[0]:
		state=[closed,sim.s.time-(1.0 if sim.s.speed==0 else 0.0)]
		shutters[p]=state
	var portion=clampf((sim.s.time-state[1])*3.6,0,1)
	var height=roundi(39*(portion if closed else 1-portion))
	if height:
		var left=origin+Vector2(56,20)
		draw_rect(Rect2(left,Vector2(28,height)),Color("4b514d"))
		for i in range(0,height,5):
			draw_rect(Rect2(left+Vector2(0,i),Vector2(28,2)),Color("222624"))
		draw_rect(Rect2(left+Vector2(0,height-2),Vector2(28,2)),Color("c68d34"))
	if closed:
		draw_rect(Rect2(origin+Vector2(63,15),Vector2(14,2)),Color("ff4932"))

func damage(origin,r):
	var t=sim.s.time+r.id*1.6
	var point=origin+{"control":Vector2(20,41),"lab":Vector2(90,39)}.get(r.kind,Vector2(24,28))
	if r.scp=="871":
		point=origin+Vector2(28,45)
	if r.kind in ["post","control","lab"] or r.scp=="871":
		draw_rect(Rect2(point-Vector2(7,5),Vector2(14,10)),Color("1b2020"))
		for side in [-1,1]:
			draw_line(point,point+Vector2(5,side*4),Color("98938a"),1)
		draw_line(point,point-Vector2(6,2),Color("999487"),1)
	draw_line(origin+Vector2(106,14),origin+Vector2(91,26),Color("232122"),2)
	draw_line(origin+Vector2(91,26),origin+Vector2(95,31),Color("232122"),2)
	draw_line(origin+Vector2(95,31),origin+Vector2(86,44),Color("232122"),1)
	if effects>=12 or zoom<0.92:
		return
	effects+=1
	for i in 6:
		var u=fposmod(t*0.68+i*0.16,1)
		var d=3+u*7
		draw_rect(Rect2(point+Vector2(sin(t+i)*4,-u*24),Vector2(d,d)),Color(0.55,0.52,0.45,0.38*(1-u)))
		if fposmod(t,1.7)<0.48:
			draw_line(point,point+Vector2((i-3)*3,5+u*14),Color("ffbf53"),1)
	if fposmod(t,5)<0.16:
		draw_rect(Rect2(origin+Vector2(18,9),Vector2(29,4)),Color("282724"))

func lifted(a):
	var y=lerpf(a.pos.y,a.next.y,a.progress)
	moving[a.pos]=y
	moving[a.next]=y

func cabin(p,origin):
	if not moving.has(p):
		var above=p+Vector2i.UP
		if above in sim.s.rooms and sim.s.rooms[above].kind=="lift":
			return
		var below=p+Vector2i.DOWN
		while below in sim.s.rooms and sim.s.rooms[below].kind=="lift":
			if moving.has(below):
				return
			below+=Vector2i.DOWN
	var y=moving.get(p,float(p.y))
	if y!=float(p.y) and abs(y-p.y)>0.5:
		return
	if abs(y-p.y)==0.5 and p.y>y:
		return
	var offset=Vector2(36,15+roundi((y-p.y)*77))
	draw_texture_rect_region(art.details,Rect2(origin+offset,Vector2(68,49)),Rect2(0,0,68,49))
