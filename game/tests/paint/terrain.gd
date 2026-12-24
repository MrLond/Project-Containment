extends "res://tests/paint/fixtures.gd"

const W=4900
const H=1694

func store(key):
	for i in 2:
		var part=img.get_region(Rect2i(i*2450,0,2450,img.get_height()))
		assert(part.save_png("res://assets/"+key+str(i)+".png")==OK)

func rock():
	start(W,H,8123)
	var noise=FastNoiseLite.new()
	noise.seed=186
	noise.frequency=0.012
	noise.fractal_octaves=4
	var table=[]
	for pair in [["251f1b","564836"],["1d1d1d","464239"],["16191b","393e40"],["151317","392d30"]]:
		var shades=[]
		for j in 9:
			shades.append(Color(pair[0]).lerp(Color(pair[1]),j/8.0))
		table.append(shades)
	for x in W:
		var offset=25*sin(x*0.006)+12*sin(x*0.013)+6*sin(x*0.042)
		for y in H:
			var n=noise.get_noise_2d(x,y*2.7)
			var z=y+offset+28*n
			var layer=0 if z<138 else 1 if z<480 else 2 if z<1100 else 3
			var vein=cos(z*0.12+sin(z*0.056))
			var index=clampi(int(3.2+5.4*n+vein),0,8)
			img.set_pixel(x,y,table[layer][index])
	for j in 43000:
		var x=rnd(1,W-12)
		var y=rnd(1,H-10)
		var c=img.get_pixel(x,y)
		var w=rnd(1,6)
		var h=rnd(1,3)
		if j%14==0:
			w+=7
			h+=2
		oval(x,y,w,h,c.darkened(0.24))
		b(x-w+1,y-h,w+2,1,c.lightened(0.067))
	for j in 1100:
		var x=rnd(40,W-40)
		var y=rnd(0,H-80)
		for i in rnd(3,10):
			var u=x+rnd(-14,14)
			var v=y+rnd(1,9)
			l(x,y,u,v,"171716")
			if i%4==0:
				l(u,v,u+18,v+3,"1d1e1e")
			x=u
			y=v
	store("strata")

func pine(x,h,y,c):
	b(x,y-h,2,h,c)
	for j in range(1,h,2):
		var r=int((j%13+3)*0.27+j*0.12)
		l(x,y-h+j,x-r,y-h+j+4,c)
		l(x,y-h+j,x+r,y-h+j+3,c)
		b(x-int(r/2.0),y-h+j,r,2,c)

func hangar(x,y,w,h):
	b(x,y-h,w,h,"414345")
	b(x,y-h+2,w,4,"343637")
	for j in range(4,w-10,15):
		b(x+j,y-h+5,3,h-5,"585853")
		for n in range(10,h-10,17):
			b(x+j+4,y-h+n,10,9,"242c30")
			for a in [0,5]:
				b(x+j+5+a,y-h+n+1,3,7,["827164","374346","ecb471","495351"][rnd(0,3)])
			b(x+j+4,y-h+n+3,10,1,"353535")
	for i in range(9,w-18,30):
		b(x+i,y-h-5,17,5,"383d40")
		b(x+i+2,y-h-7,13,2,"444747")

func tower(x):
	for dx in [-14,12]:
		b(x+dx,166,4,56,INK)
	for i in [169,193]:
		for t in 2:
			l(x-10+t,i,x+12+t,i+23,INK)
			l(x-10+t,i+23,x+12+t,i,INK)
	b(x-24,165,48,5,INK)
	b(x-19,148,38,17,"313639")
	b(x-23,147,46,3,INK)
	for i in 4:
		b(x-16+i*9,151,7,9,"d49c57")
		b(x-16+i*9,151,7,4,"ebc57e")
	b(x+9,127,1,20,INK)
	b(x+8,126,3,2,"ff7751")
	l(x-12,139,x-12,147,INK)
	l(x-12,143,x-20,137,INK)
	b(x-30,163,9,3,"fcd493")
	glow(x-26,166,12,10,"ffc167",0.26)

func street():
	start(W,260,1316)
	for j in 225:
		var t=smoothstep(22,192,j)
		b(0,j,W,1,Color("26333e").lerp(Color("dea478"),t))
	oval(2607,142,14,14,"ffe3ab")
	for i in 240:
		var x=rnd(0,W)
		var y=rnd(52,150)
		var c=img.get_pixel(mini(W-1,x),y).darkened(0.09)
		oval(x,y,rnd(12,66),rnd(1,3),c)
	for n in 2:
		var d=0
		for i in W:
			d=clampi(d+rnd(-1,1),-6,6)
			var y=roundi(154+16*n+sin(i*0.016+n)*12+cos(i*0.067)*4+d)
			b(i,y,1,224-y,"655f5d" if n==0 else "4a4b49")
	for i in range(6,W-12,5):
		pine(i,rnd(12,37),198,"3a4340")
	b(0,198,W,28,"292f30")
	for x in [188,810,1440,1980,2290,2519,2810,3900]:
		hangar(x,213,rnd(86,150),rnd(38,59))
	for i in range(1430,4100,440):
		for dx in [0,17]:
			b(i+dx,133,8,66,"484545")
			b(i+dx,133,3,66,"635658")
			for j in [132,147,162]:
				b(i+dx,j,8,7,"a48669")
	for i in range(6,W-12,14):
		if abs(i-2450)>180 or rnd(0,3)==0:
			pine(i,rnd(21,51),219,"242d2b")
	for x in range(60,W-64,110):
		b(x,153,3,71,INK)
		b(x-8,157,18,2,INK)
		for i in [0,5]:
			cable(x,158+i,x+110,13+i,INK)
	for x in range(0,W,30):
		b(x,195,2,29,INK)
		l(x,195,x-4,188,INK)
		for j in range(0,30,5):
			l(x+j,198,x+j+22,220,"444749")
			l(x+j,220,x+j+22,198,"242a29")
		for y in [190,193,198,219]:
			b(x,y,30,1,INK)
	for x in [1690,2100,2230,2670,3160,3940]:
		tower(x)
	for x in range(110,W,174):
		if abs(x-2450)<65:
			continue
		b(x,173,2,50,INK)
		l(x,174,x+9,165,INK)
		b(x+8,165,12,3,INK)
		b(x+9,168,10,2,"ffe39d")
		glow(x+13,171,24,19,"ffbd5c",0.36)
	var x=2450
	case_at(x-63,180,126,46,"807767")
	b(x-66,177,132,5,"353838")
	b(x-68,176,136,2,"a39a85")
	case_at(x-22,184,44,40,"484c49")
	for i in range(188,222,4):
		b(x-20,i,40,2,"282e2e")
	for dx in [-57,28]:
		case_at(x+dx,190,29,19,"d2a364")
		for j in [1,9,19]:
			b(x+dx+j,191,2,17,DARK)
		b(x+dx,197,29,1,INK)
		glow(x+dx+14,199,22,18,"ffad4c",0.29)
	for dx in [-26,22]:
		stripes(x+dx,193,4,30)
	case_at(x-34,161,68,17,DARK)
	mark(x-27,165,"SITE-07","ece4c8",2)
	b(x+37,131,2,45,INK)
	for i in 6:
		l(x+38,134+i*4,x+50-i,134+i*4,INK)
	b(x+36,129,4,3,"ff4524")
	for dx in [-86,80]:
		case_at(x+dx,207,6,17,"b58c53")
		b(x+dx+1,204,4,4,"ea552b")
		b(x+dx-12,211,32,3,PAPER)
		for j in 4:
			b(x+dx-12+8*j,211,4,3,RED)
	b(0,222,W,3,"98917c")
	b(0,225,W,9,"484947")
	b(0,234,W,26,"292925")
	for i in range(0,W,26):
		b(i,229,13,1,"c8b582")
	for i in range(0,W,14):
		b(i,238,11,rnd(1,5),"343430")
	b(x-33,234,66,26,INK)
	for dx in [-33,27]:
		pipe_v(x+dx,234,26)
	for i in range(-18,20,6):
		b(x+i,234,2,26,MID)
	for y in [238,254]:
		b(x-24,y,48,1,"4e5150")
	store("horizon")
