extends Control

const PX := 1.75
const TILE := Vector2(80,44)
const UNIT := TILE*PX
var art = preload("res://scripts/art.gd").new()
var motion=preload("res://scripts/motion.gd").new()
var sim:
	set(value):
		if sim:
			sim.stepped.disconnect(on_step)
			sim.restored.disconnect(reset_fx)
		sim=value
		if sim:
			sim.stepped.connect(on_step)
			sim.restored.connect(reset_fx)
			reset_fx()
const Crew=preload("res://scripts/crew.gd")
var quality=2
var dim=false
var follow=0
var no_hud=false
var debug_routes = false
var zoom := 2.45
var lens := 2.45
var shutters := {}
var busy := {}
var effects := 0

func on_step():
	motion.snapshot(sim)

func reset_fx():
	shutters.clear()
	motion.reset(sim)

func figure(role,id,frame,pos,facing=1,tint=Color.WHITE):
	var dst=Rect2(pos-Vector2(13,24.5),Vector2(facing*26,26))
	draw_texture_rect_region(Crew.SHEETS[role],dst,Crew.region(id,frame),tint)

func landscape():
	var roof=sim.top_floor*77-38
	var span=(size*PX/lens).max(Vector2(2450,0))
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
	if sim.s.get("core",false):
		var night=clampf(cos(motion.clock*TAU/sim.DAY)+0.25,0,1)
		draw_rect(Rect2(-span.x,roof-260,span.x*2,260),Color(0.03,0.08,0.2,0.62*night))
	if sim.s.get("v2",false): sim.Perimeter.draw(self,roof)
	if sim.s.raiders or sim.s.alert:
		var beacon=Color("ff6433") if dim or int(motion.clock*4)%2 else Color("692218")
		draw_rect(Rect2(-24,roof-79,48,3),beacon)
	for enemy in sim.s.raiders:
		if enemy.get("approach",0)>0:
			var pose=motion.get_pose(sim,enemy)
			var foot=pose.at(motion.alpha)
			draw_rect(Rect2(foot-Vector2(9,1),Vector2(18,2)),Color("191b19"))
			figure("raid",enemy.id,Crew.frame(pose,motion.clock,motion.alpha,enemy.id),foot)
			draw_rect(Rect2(foot-Vector2(3,30),Vector2(6,2)),Color("ff693b"))
			draw_rect(Rect2(foot-Vector2(1,28),Vector2(2,2)),Color("ff693b"))

func actor(a):
	var pose=motion.get_pose(sim,a)
	var pos=pose.at(motion.alpha)
	var direction=pose.direction
	if lens>=1.15 and pose.act!=86:
		draw_rect(Rect2(pos-Vector2(7,1),Vector2(15,2)),Color("1214139e"))
	var frame=Crew.frame(pose,motion.clock,motion.alpha,a.id)
	figure(a.role,a.id,frame,pos,direction,Color("ffc9b6") if pose.hit>motion.clock and not dim else Color.WHITE)
	if pose.hit>motion.clock and not dim:
		draw_line(pos+Vector2(-7,-16),pos+Vector2(-11,-19),Color("f69b63"),1)
	if follow==a.id and not no_hud:
		draw_line(pos+Vector2(-3,1),pos+Vector2(3,1),Color("e7bc65"),1)
	if not no_hud and a.has("waiting") and lens>1.3:
		draw_string(ThemeDB.fallback_font,pos-Vector2(3,27),str(a.waiting+1),0,-1,7,Color("f5d296"))
	if not no_hud and a.working and a.role in ["engineer","doctor"] and pose.act in [68,98]:
		var pin=pos-Vector2(1,31+sin(motion.clock*4))
		var tint=Color("f4c574") if a.role=="engineer" else Color("b8ebcc")
		draw_rect(Rect2(pin,Vector2(3,7)),tint)
		draw_rect(Rect2(pin+Vector2(-2,2),Vector2(7,3)),tint)
	if a.shot>0 and not dim:
		var tip=pos+Vector2(12*direction,-15)
		draw_line(tip,tip+Vector2(8*direction,-1),Color("ffb14d"),3)
		draw_line(tip,tip+Vector2(5*direction,0),Color("fff8bf"),1)
		draw_line(tip,tip+Vector2(4*direction,3),Color("ffc35e"),1)
	if lens>=2 and not pose.cycles and pose.act and not a.has("ride"):
		tools_at_hand(a,pose,pos,direction)
	if a.get("loot",""):
		item(a.loot,pos-Vector2(0,26))
	var max_hp=sim.C.STAFF[a.role][4]+(30*sim.s.training[1] if a.role=="guard" else 0) if a.role!="raid" else 42+mini(32,sim.day()*2)
	if not no_hud and a.hp < max_hp:
		if a.hp<=max_hp*0.2:
			draw_rect(Rect2(pos-Vector2(2,35),Vector2(5,2)),Color("e96149"))
			draw_rect(Rect2(pos-Vector2(0,37),Vector2(1,6)),Color("e96149"))
		draw_rect(Rect2(pos-Vector2(8,28),Vector2(16,2)),Color("652c28"))
		draw_rect(Rect2(pos-Vector2(8,28),Vector2(16*maxf(0,a.hp/max_hp),2)),Color("aec279"))
	elif not no_hud and lens>=4.0 and a.role=="d":
		draw_string(ThemeDB.fallback_font,pos-Vector2(10,26),"D-%03d"%a.id,0,-1,6,Color("ffe2aa"))
	if not no_hud and lens>=1.6:
		var job=sim.s.tasks.get(a.id)
		if job and job.get("reason","")=="Маршрут заблокирован":
			draw_string(ThemeDB.fallback_font,pos-Vector2(6,31),"×",0,-1,9,Color("ffba6b"))
	if debug_routes and not no_hud:
		var p = a.pos
		for i in 32:
			if p == a.goal:
				break
			var q=sim.step(p,a.goal,a.role=="mtf")
			if q==sim.NONE:
				break
			draw_line(Vector2(p)*UNIT,Vector2(q)*UNIT,Color("d9c46f"),1)
			p=q

func tools_at_hand(a,pose,pos,direction):
	var tip=pos+Vector2(6*direction,-13)
	var phase=int(motion.clock*7+a.id)%6
	if pose.act==56 and a.role=="science":
		var job=sim.s.tasks.get(a.id,{})
		if job.get("type","")!="test": return
		var ink=Color("f4d396") if job.target=="500" else Color("92c7c6")
		draw_rect(Rect2(tip-Vector2(2,2),Vector2(6,5)),Color("283336"))
		draw_rect(Rect2(tip-Vector2(1,1),Vector2(4,2)),ink)
		draw_line(tip+Vector2(0,-2),tip+Vector2(direction*(2+phase%3),-5),Color("d0cfc2"),1)
	elif pose.act==98 and a.working:
		draw_rect(Rect2(tip+Vector2(-1,phase%3),Vector2(4,2)),Color("dfede3"))
	elif pose.act==68:
		var task=sim.s.tasks.get(a.id,{})
		if task.get("type")=="project":
			draw_rect(Rect2(tip+Vector2(3*direction,-4),Vector2(2,9)),Color("e2be69"))
	elif pose.act==86:
		# Pillow and folded blanket follow the reserved berth.
		draw_rect(Rect2(pos-Vector2(2,7),Vector2(10,6)),Color("637e86"))
		draw_rect(Rect2(pos-Vector2(2,7),Vector2(2,6)),Color("adc4c0"))

func item(id,foot):
	var index=art.OBJECTS.find(id)
	if index>=0:
		draw_texture_rect_region(art.details,Rect2(foot-Vector2(12,20),Vector2(24,20)),Rect2(70+index*25,22,24,20))

func machine(base,id,active,missing):
	if id=="914":
		var rotation=motion.rotor+motion.rotation*motion.alpha
		var frame=floori(rotation)%8
		for i in 2:
			var offset=frame if i==0 else (8-frame)%8
			draw_texture_rect_region(art.details,Rect2(base+Vector2(47+25*i,24),Vector2(19,19)),Rect2(70+20*offset,0,19,19))
		if active:
			draw_rect(Rect2(base+Vector2(69,23+sin(rotation*PI/4)*2),Vector2(3,5)),Color("f7c77b"))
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
			draw_rect(Rect2(base+Vector2(x,47),Vector2(1,4+int(motion.clock*7+i*2)%9)),Color("a7402f"))

func shutter_fraction(p):
	var closed=false
	for q in sim.links[p]:
		if sim.blocked(q):
			closed=true
	var state=shutters.get(p)
	if state==null or state.id!=sim.s.rooms[p].id:
		state={"id":sim.s.rooms[p].id,"target":closed,"from":float(closed),"since":motion.clock}
		shutters[p]=state
	var elapsed=motion.clock-state.since
	var portion=lerpf(state.from,float(state.target),smoothstep(0,0.38,elapsed))
	if closed!=state.target:
		state.from=portion
		state.target=closed
		state.since=motion.clock
	return portion

func sealed(p,origin):
	var height=39*shutter_fraction(p)
	if height:
		var left=origin+Vector2(56,20)
		draw_rect(Rect2(left,Vector2(28,height)),Color("4b514d"))
		for i in range(0,floori(height),5):
			draw_rect(Rect2(left+Vector2(0,i),Vector2(28,2)),Color("222624"))
		draw_rect(Rect2(left+Vector2(0,height-2),Vector2(28,2)),Color("c68d34"))
	if shutters[p].target:
		draw_rect(Rect2(origin+Vector2(63,15),Vector2(14,2)),Color("ff4932"))

func damage(origin,r):
	var t=motion.clock+r.id*1.6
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
	if not quality or effects>=12 or lens<0.92:
		return
	effects+=1
	for i in 6:
		var u=fposmod(t*0.68+i*0.16,1)
		var d=3+u*7
		draw_rect(Rect2(point+Vector2(sin(t+i)*4,-u*24),Vector2(d,d)),Color(0.55,0.52,0.45,0.38*(1-u)))
		if not dim and fposmod(t,1.7)<0.48:
			draw_line(point,point+Vector2((i-3)*3,5+u*14),Color("ffbf53"),1)
	if fposmod(t,5)<0.16:
		draw_rect(Rect2(origin+Vector2(18,9),Vector2(29,4)),Color("282724"))

func cabin(p,origin):
	var key=motion.shaft(sim,p)
	var c=motion.cabins.get(key)
	var y=lerpf(c.start,c.end,motion.alpha) if c else key.y*UNIT.y
	if floori(y/UNIT.y+0.5)!=p.y:
		return
	var offset=Vector2(36,15+y-p.y*UNIT.y)
	var base=origin+offset
	draw_texture_rect_region(art.details,Rect2(base,Vector2(68,49)),Rect2(0,0,68,49))
	var gap=roundi(29*lerpf(c.before,c.door,motion.alpha)) if c else 0
	if gap>0:
		draw_rect(Rect2(base+Vector2(5,9),Vector2(58,37)),Color("162129"))
		draw_rect(Rect2(base+Vector2(5,10),Vector2(58,2)),Color("91f5cf"))
		draw_rect(Rect2(base+Vector2(5,40),Vector2(58,2)),Color("506365"))
		if gap<29:
			var panel=Vector2(29-gap,37)
			draw_texture_rect_region(art.details,Rect2(base+Vector2(5,9),panel),Rect2(Vector2(5+gap,9),panel))
			draw_texture_rect_region(art.details,Rect2(base+Vector2(34+gap,9),panel),Rect2(Vector2(34,9),panel))
	var phase=sim.s.lifts[key].phase
	var lamp=Color("f0b066") if phase=="exit" else Color("94d9ad") if phase=="board" else Color("8ba3ad")
	draw_rect(Rect2(base+Vector2(24,3),Vector2(20,3)),lamp)
	if lens>2 and not no_hud:
		draw_string(ThemeDB.fallback_font,base+Vector2(0,7),sim.lifts.LABELS[phase],HORIZONTAL_ALIGNMENT_CENTER,68,7,Color("141a1e"))
