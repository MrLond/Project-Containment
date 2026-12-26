extends "res://scripts/surface.gd"

const BRASS=Color("dfb25d")
const MINT=Color("8fd4bf")
const IRON=Color("263338")
const BONE=Color("d8d5be")
const ASH=Color("59686a")
const WARN=Color("ec684a")
const LAYERS=["Обычный вид","Электроснабжение","Оборудование","Зоны содержания","Персонал","Исследования","Безопасность","Вентиляция","Допуск","Защита","Загрязнение"]
var building := false
var layer=0
var hovered=null
var selected=null
var openings={}
var population={}

func reset_fx():
	openings.clear()
	follow=0
	super()
var workers={}
var supply={}
var detail=1

func block(b,x,y,w,h,tint):
	draw_rect(Rect2(b+Vector2(x,y),Vector2(w,h)),tint)

func screen_at(b,x,y,w,h,on,tint,phase,chart=false):
	block(b,x-2,y-2,w+4,h+4,IRON)
	block(b,x,y,w,h,Color("162226"))
	if not on: return
	if not detail: return
	if detail>1: block(b,x-4,y-4,w+8,h+8,Color(tint,0.09))
	if chart:
		for i in w-2:
			var d=(i+phase)%11
			var v=1 if d==5 else 3 if d==6 else -2 if d==7 else 0
			block(b,x+1+i,y+floori(h*0.55)-v,1,1,tint)
	else:
		for i in 3:
			block(b,x+1,y+1+i*2,2+(int(phase/3.0)+i*7)%(w-3),1,tint)

func bench(b,x,w):
	block(b,x,49,w,15,IRON)
	block(b,x+1,50,w-2,2,BONE)
	for side in [x+3,x+w-6]:
		block(b,side,52,3,11,ASH)
	block(b,x+7,53,w-14,10,Color("3a4545"))

func fan(b,x,y,t,on):
	block(b,x-9,y-9,19,19,IRON)
	draw_circle(b+Vector2(x,y),8,Color("111b1f"))
	for i in 4:
		var v=Vector2.from_angle(i*PI/2+(t if on else 0))
		draw_line(b+Vector2(x,y)+v*2,b+Vector2(x,y)+(v*7).round(),ASH,3)
	block(b,x-1,y-1,3,3,STEEL)

const STEEL=Color("98a5a3")
func instruments(p,b,r,alarm):
	var s=sim.s
	var kind=r.kind
	var on=r.get("powered",true) and not r.broken
	var t=(motion.clock if detail else 0.0)+r.id*1.73
	var k=int(t*6)%900
	var tint=WARN if alarm else MINT
	var study=s.get("study",{})
	var active=study and p in [study.site,study.home,study.lab,study.gear]
	var job=workers.get(p,"")
	var level=s.rooms.get(r.get("parent",p),r).level
	if on and detail>1:
		var glow=Color("ffe7aa09") if kind in ["canteen","dorm","shop","lounge"] else Color("bbe5ee0b")
		for i in 4:
			block(b,19-i*4,11+i*9,33+i*8,9,glow)
		block(b,8,61,124,3,Color("10171933"))
	if r.id%3==0 and kind not in ["lift","gate","stairs"]:
		block(b,109,17,14,9,IRON)
		for i in 3: block(b,110,18+i*2,12,1,ASH)
		if on: block(b,110+k%10,24,2,1,MINT)
	elif r.id%3==1:
		block(b,13,16,7,9,BONE)
		block(b,13,16,7,2,BRASS)
		for i in 2: block(b,14,20+i*2,5-i,1,ASH)
	match kind:
		"generator","backup":
			var grid=s.get("grid",{})
			var run=on and (kind=="generator" or grid.get("backup",false))
			var load_ratio=clampf(float(grid.get("load",0))/maxf(1,grid.get("main",1)),0,1)
			for x in [35,69,103]:
				fan(b,x,42,t*(1.9+load_ratio*4),run)
				for i in 6:
					block(b,x-11+i*4,53,3,2,(BRASS if i>3 else MINT) if run and i<6*load_ratio else IRON)
			for x in [29,63,97]:
				block(b,x,18,6,12,IRON)
				block(b,x+1,18,2,11,STEEL)
				block(b,x-2,20,10,2,ASH)
		"control","monitor","office","response":
			block(b,26,17,54,23,IRON)
			for i in 3:
				for j in 2:
					var v=Vector2(28+17*i,19+10*j)
					block(b,v.x,v.y,15,8,Color("142127"))
					if on:
						block(b,v.x+1,v.y+4,13,1,ASH)
						block(b,v.x+2+i*3,v.y+2,4,4,tint if alarm or int(t+i)%3==j else STEEL)
						block(b,v.x+(k+i)%14,v.y,1,8,Color(tint,0.3))
			if kind=="control" and on and detail>1:
				# A schematic of built cells on the current floor.
				block(b,27,17,51,10,Color("162226"))
				for col in range(-12,13):
					var cell=Vector2i(col,p.y)
					if cell in s.rooms:
						var room=s.rooms[cell]
						block(b,51+2*col,20,1,4,WARN if room.broken or room.scp in s.events else BRASS if room.scp else MINT)
			if kind=="office":
				bench(b,18,104)
				for x in [36,94]:
					block(b,x,51,11,4,ASH)
					block(b,x+4,55,3,8,IRON)
					block(b,x,62,11,2,ASH)
				for x in [49,81]: screen_at(b,x,40,11,7,on,MINT,k)
				block(b,68,46,8,3,BONE)
		"lab","testlab":
			screen_at(b,85,40,12,7,on,BRASS if active else MINT,k)
			for i in 4:
				block(b,24+i*4,45,2,3,[MINT,BRASS,STEEL,WARN][(i+r.id)%4])
			if active:
				block(b,46,37,2,10,BRASS)
				block(b,45,36+k%7,11,1,MINT)
		"clinic","ward","quarantine":
			for dx in [24,82]:
				bench(b,dx,34)
				block(b,dx,50,34,4,Color("ccd9d8"))
				block(b,dx,47,8,4,BONE)
				if motion.beds_used.get(p,0)>3:
					block(b,dx,31,34,4,STEEL)
			block(b,91,27,1,26,STEEL)
			block(b,88,27,7,2,STEEL)
			block(b,89,30,4,7,Color("d0ecdf"))
			screen_at(b,62,27,21,11,on,MINT,k,supply.get(p,false))
		"shop":
			for i in 7:
				var x=24+i*7
				block(b,x,27,2,8+i%3,STEEL)
				block(b,x-1,34,4,5 if i%2 else 3,BRASS if i%3 else WARN)
			bench(b,18,60)
			block(b,34,45,14,4,ASH)
			block(b,44,41,4,6,STEEL)
		"canteen","lounge":
			block(b,17,20,106,38,Color("505c59"))
			block(b,18,21,104,11,Color("b1b8ab"))
			for x in [20,46,72,98]:
				block(b,x,22,23,9,STEEL)
				block(b,x+16,26,5,1,IRON)
			if kind=="canteen":
				for x in [27,38,49,60]:
					block(b,x,35,7,2,IRON)
					block(b,x+3,35,1,7,STEEL)
					block(b,x+1,40,5,3,STEEL)
				block(b,70,34,19,10,IRON)
				block(b,72,36,13,6,Color("77614b"))
				block(b,86,36,2,2,BRASS if on else ASH)
			else:
				block(b,48,33,42,12,Color("84634b"))
				block(b,53,35,32,8,Color("b4906a"))
			for x in [34,94]:
				block(b,x,49,12,14,IRON)
				block(b,x,50,12,4,Color("86593c"))
			bench(b,46,48)
			for x in [49,76]:
				block(b,x,47,15,2,STEEL)
				block(b,x+3,45,8,2,BRASS)
				block(b,x+2,46,4,1,MINT)
			if kind=="canteen":
				block(b,99,39,13,8,IRON)
				block(b,98,38,15,2,STEEL)
				if on and p in busy and detail>1:
					for i in 4: block(b,102+int(sin(t*4+i)*3),37-(k+i*3)%10,4,3,Color("eae4cd60"))
		"dorm":
			block(b,7,13,126,51,Color("273338"))
			for y in [25,44,59]: block(b,10,y,119,1,Color("3b494e"))
			for x in [16,54,92]:
				for y in [32,51]:
					block(b,x,y,32,5,STEEL)
					block(b,x,y-2,8,3,BONE)
					block(b,x,y+5,32,2,IRON)
					block(b,x-1,y-4,2,17,ASH)
					block(b,x+31,y-4,2,17,ASH)
				block(b,x,17,13,7,Color("826543"))
				block(b,x,20,13,1,Color("ab895e"))
				block(b,x+22,17,5,7,ASH)
				block(b,x+22,17,5,2,STEEL)
				block(b,x+4,15,6,2,IRON)
				block(b,x+15,19,5,5,BONE)
		"post","barracks":
			for x in [99,106,113]:
				block(b,x,25,6,32,ASH)
				block(b,x+2,28,2,23,IRON)
				block(b,x+1,44,4,8,IRON)
				block(b,x,39,3,3,BRASS)
			screen_at(b,31,24,16,8,on,tint,k)
		"block":
			for i in 3:
				var x=18+35*i
				block(b,x,24,31,37,Color("223038bb"))
				block(b,x,47,27,5,STEEL)
				block(b,x,46,8,2,BONE)
				for dx in 6: block(b,x+dx*6,24,2,37,IRON)
				draw_string(ThemeDB.fallback_font,b+Vector2(x+8,22),"%02d"%(r.id+i),0,-1,7,BONE)
		"wash":
			for x in [22,58,94]:
				block(b,x,25,22,19,IRON)
				block(b,x+1,26,20,17,STEEL)
				block(b,x,46,22,5,BONE)
				block(b,x+9,51,4,12,ASH)
		"shelter":
			block(b,22,49,96,12,IRON)
			block(b,23,48,94,5,Color("867c58"))
			for x in [29,91]:
				block(b,x,31,17,12,Color("636947"))
				block(b,x+6,35,6,3,BONE)
		"entry","hall","safe_hall","euclid_hall","keter_hall","stairs":
			block(b,19,18,32,8,IRON)
			block(b,23,21,20,2,MINT if on else ASH)
			for i in 4:block(b,42+i,18+i,1,8-2*i,STEEL)
	if level>1:
		for i in level-1:
			screen_at(b,17+i*17,30,11,8,on,BRASS,k+i,true)
	if r.scp and r.scp not in s.stolen:
		containment(b,r,on,active and study.stage in [2,3,4],k)
	if active:
		block(b,40,5,60,6,IRON)
		for i in 7: block(b,43+i*8,7,6,2,BRASS if i==study.stage else MINT if i<study.stage else ASH)
	if kind=="gate":
		var sensor=Vector3i(p.x,p.y,1)
		var active_gate=motion.clock-motion.doors.get(sensor,-10.0)<0.4
		var locked_gate=shutter_fraction(p)>0.1
		var lamp=WARN if locked_gate else ASH if not on else BRASS if active_gate else MINT
		for x in [47,90]:
			block(b,x,21,3,6,lamp)
			if active_gate and not locked_gate:
				block(b,x,28+k%27,3,3,BRASS)
	if kind=="control" and on and active and study.id=="012":
		# The operator sees an indirect thermal trace at the remote station.
		screen_at(b,52,22,22,12,true,BRASS,k,true)
	if on and active and study.site==p and study.stage in [2,3,4]:
		var duration=sim.ops.O.PROTOCOLS[study.id][study.stage+3]
		block(b,43,10,54*clampf(study.elapsed/maxf(duration,0.1),0,1),1,MINT)
	if job=="repair" or job=="project" and p in s.get("projects",{}):
		block(b,24,35,19,19,IRON)
		block(b,43,34,7,21,ASH)
		for i in 4: block(b,26,37+i*4,12-i,2,BRASS if i==k%4 else STEEL)
		block(b,28,52,3,1,MINT if on else ASH)
	if alarm and on: block(b,8,9,124,5,Color("df44292c"))

func containment(b,r,on,test,k):
	var fault=r.get("fault","")!=""
	var incident=r.scp in sim.s.events
	var ink=WARN if incident else BRASS if fault else MINT if on else ASH
	screen_at(b,102,31,14,9,on,ink,k,test)
	for x in [12,122]:
		block(b,x,30,4,27,IRON)
		for i in 4:block(b,x+1,33+i*6,2,3,ink)
	match r.scp:
		"500":
			for i in 4:
				block(b,77+i*4,40,3,6,BONE)
				block(b,77+i*4,39,3,2,WARN)
			if test: block(b,50,28+k%16,17,1,BRASS)
		"914":
			block(b,40,48,60,3,IRON)
			for i in 9: block(b,40+i*6+(k%6 if test else 0),48,2,2,ink)
		"018":
			for x in [45,79]:
				block(b,x,25,5,26,Color("648f948c"))
				if test: block(b,x-1,26+k%22,7,2,BRASS)
		"012":
			block(b,48,20,44,5,IRON)
			if test:
				for i in 4:block(b,53+i*10,26+(i+k)%15,6,1,Color("e49979"))
		"871":
			for x in [24,91]:
				block(b,x,20,5,40,IRON)
				for i in 6:block(b,x,22+i*6,4,2,BRASS)
			if test: block(b,56,47,2+k%26,2,ink)

func entry_door(p,b,r):
	var left=sim.s.rooms.get(p+Vector2i.LEFT)
	if not left or left.get("parent",p+Vector2i.LEFT)==r.get("parent",p): return
	var locked=sim.blocked(p)!=sim.blocked(p+Vector2i.LEFT) or r.get("isolated",false) or left.get("isolated",false)
	var dark=not r.get("powered",true) or not left.get("powered",true)
	var jam=r.broken or left.broken
	var active=not locked and (jam or motion.clock-motion.doors.get(p,-10.0)<0.3)
	var state=openings.get(p,Vector2(0,motion.clock))
	state.x=move_toward(state.x,float(active),maxf(0,motion.clock-state.y)*6)
	state.y=motion.clock
	openings[p]=state
	var secure=["block","gate","shelter","quarantine"]
	var strong=r.zone or left.zone or r.kind in secure or left.kind in secure
	var w=10 if strong else 6
	var tint=WARN if locked else BRASS if jam else ASH if dark else BONE if active else MINT
	block(b,-w*0.5,20,w,7,IRON)
	block(b,-2,22,4,2,tint)
	var extent=roundi(37*(1-state.x))
	if extent>0:
		block(b,-w*0.5,27,w,extent,IRON)
		block(b,1-w*0.5,27,w-2,extent,Color("824236") if locked else ASH)
		block(b,-1,27,1,extent,STEEL)
		if strong:
			for i in range(0,extent,6): block(b,-4,27+i,8,1,BRASS if locked else IRON)
		if r.kind=="quarantine" or left.kind=="quarantine":
			block(b,-4,27,2,extent,BONE)

func overlay(p,b,r,alarm):
	var ink=MINT
	var tag=""
	var grid=sim.s.get("grid",{})
	var active=sim.s.get("study",{})
	var online=r.get("powered",true)
	if r.broken or not online or r.get("fault","") or sim.blocked(p):
		tag="РЕМ" if r.broken else "0 кВт" if not online else "!" if r.get("fault","") else "ЗАКР"
		ink=WARN
	elif workers.get(p)=="repair":
		tag="РЕМ"
		ink=BRASS
	match layer:
		7: tag="Фильтр" if r.get("filtered",false) else "Нет фильтра"
		8: tag="L%d"%r.get("access",0)
		9: tag="Класс %d"%r.get("strength",1)
		10: tag="%.0f%% • %.0f%%"%[r.get("air",0),r.get("dirt",0)]
		1:
			var power=sim.K.POWER.get(r.kind,2)
			tag=str(r.get("draw",0))+" кВт"
			if power<0 and not r.has("parent"):
				tag="+%d"%(-power*r.level if online and (r.kind!="backup" or grid.get("backup",false)) else 0)
		2:
			tag=sim.ops.O.WEAR[r.wear]
			if r.wear: ink=BRASS if r.wear==1 else WARN
		3:
			if r.zone:
				tag=(r.dept if sim.s.get("v2",false) else sim.sector(r.kind)).to_upper()+" %02d"%r.zone
				ink=art.accent(sim.sector(r.kind))
		4: tag="%d чел."%population.get(p,0)
		5:
			if active and p in [active.site,active.home,active.lab,active.gear]:
				tag=sim.ops.O.STAGES[active.stage]
				ink=BRASS
		6:
			if alarm or p.y in sim.s.get("hot",{}):
				tag="ТРЕВОГА"
				ink=WARN
			elif p.y in sim.s.get("coverage",{}): tag="ОБЗОР"
	if (hovered==p or selected==p) and not building:
		draw_rect(Rect2(b,UNIT).grow(-1),Color(ink,0.65),false,1)
		if not tag: tag="№%03d  •  ур. %d"%[r.id,r.level]
	if tag:
		if lens<0.7:
			block(b,8,5,124,6,ink)
		else:
			var sz=clampi(roundi(18/lens),7,14)
			var width=minf(138,ThemeDB.fallback_font.get_string_size(tag,0,-1,sz).x+8)
			block(b,70-width/2,-6,width,sz+4,IRON)
			draw_string(ThemeDB.fallback_font,b+Vector2(1,sz-4),tag,HORIZONTAL_ALIGNMENT_CENTER,138,sz,ink)
