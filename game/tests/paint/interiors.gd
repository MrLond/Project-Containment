extends "res://tests/paint/fixtures.gd"

func interior(k,v):
	match k:
		"clinic":
			for x in [8,86]:
				shadow(x,58,43)
				case_at(x,49,43,5,"d3e0d7")
				for u in [x+2,x+37]:
					b(u,54,3,6,DARK)
				b(x,43,4,9,MID)
				b(x+4,46,10,3,PAPER)
				b(x+14,45,26,5,"629697")
				monitor(x+8,23,22,14,v)
			case_at(56,19,24,21,PAPER)
			b(65,22,6,15,RED)
			b(60,27,16,5,RED)
		"shop":
			desk(9,88)
			case_at(15,18,66,21,"805c3d")
			for x in range(20,78,10):
				b(x,22,2,13,EDGE)
				b(x-2,22+v,6,4,MID)
			locker(103,17,20,42,"8b7449")
			stripes(10,50,82,4)
			panel(87,26)
		"shelter":
			vault("keter",v)
			for x in [8,96]:
				case_at(x,46,35,12,"706443")
				stripes(x,46,34,3)
			case_at(48,17,44,11,"364f38")
			mark(52,20,"B-07",PAPER)
		"lab": lab(v)
		"control": control(v)
		"block","barracks": quarters(k=="block",v)
		"lift": lift(v)
		"hall","safe_hall","euclid_hall","keter_hall": corridor(k,v)
		_: vault(k,v)

func lab(v):
	var x=12+v*62
	case_at(x,17,46,16,"d9d5bd")
	for i in 2:
		var u=x+2+i*21
		case_at(u,19,20,12,"48605c")
		for n in 4:
			var a=u+2+n*4
			var h=rnd(4,8)
			b(a,30-h,3,h,"99b4ab")
			b(a+1,28-h,1,2,"e5e9d8")
			b(a+1,27-h,1,1,RED)
			b(a,28,3,2,["b67d36","628b81","8e6648"][n%3])
	desk(8,68)
	desk(80,51)
	for i in [8,25,42,59,80,97,114]:
		case_at(i,49,17,11,"c1c6be")
		b(i+5,51,7,1,MID)
	for u in [15,29,106]:
		for i in 4:
			var a=u+3*i
			b(a,40,2,7,"d2eeee")
			b(a,43,2,3,["60ac94","ce9c44","ad5a43"][i%3])
			b(a-1,39,3,1,MID)
		b(u-1,44,13,1,"81694b")
		b(u-1,46,13,1,"594335")
	var a=48
	b(a,45,17,2,INK)
	b(a+1,44,15,2,"dadccd")
	b(a+4,42,5,2,DARK)
	b(a,41,12,1,INK)
	for j in 3:
		l(a+10+j,44,a+14+j,37,MID)
		l(a+14+j,37,a+9+j,32,PAPER)
	for j in 4:
		l(a+3+j,39,a+9+j,30,"e2e0cd")
	l(a+3,39,a+6,40,INK)
	l(a+8,29,a+13,31,INK)
	oval(a+12,37,2,2,DARK)
	pc(82)
	chair(83+v*5)
	b(121,33,1,14,INK)
	l(117,35,125,35,MID)
	oval(121,42,3,4,"a9ced1")
	oval(121,44,3,2,"557f9d")
	var u=95-v*70
	b(u,20,13,11,PAPER)
	for j in 3:
		b(u+2,22+j*3,8-j,1,MID)
	cctv(65,13)

func control(v):
	case_at(20,15,77,25,"323f3d")
	for i in 7:
		var x=24+i*10
		var y=19+rnd(0,7)
		var h=rnd(6,11)
		var color=["c1cbaa","b8ac6c","6f9084"][i%3]
		b(x,y,8,h,color)
		b(x+1,y+1,6,h-2,"44524a")
		b(x+4,y+h,1,36-y-h,color)
		p(x+4,37,"dc5439")
	b(24,36,68,1,"b7c9a1")
	for i in 3:
		case_at(101+i*9,17,9,42,DARK)
		for j in 9:
			b(103+i*9,20+j*4,5,2,"66706c")
			p(104+i*9,20+j*4,WARN if j%3 else "7fc87f")
	desk(10,83)
	for i in range(13,86,16):
		monitor(i,36,15,11,(i+v)%4)
	chair(22+v*8)
	chair(68-v*6)
	cctv(10,13)

func bunk(x,prison):
	shadow(x,58,40)
	for y in [40,56]:
		b(x,y,39,3,INK)
		b(x+1,y,37,1,EDGE)
		b(x+2,y-3,35,3,"c9c3aa")
		b(x+3,y-5,8,2,"ebdfc3")
		b(x+12,y-4,24,5,"676e68" if prison else "586440")
		for i in [14,23,31]:
			b(x+i,y-4,1,4,"92917c")
		l(x+10,y-4,x+14,y-4,PAPER)
	for dx in [0,37]:
		b(x+dx,29,2,31,DARK)
		b(x+dx,30,1,28,EDGE)
	for j in range(39,59,4):
		b(x+29,j,9,1,INK)
	b(x+29,37,1,22,DARK)
	b(x,31,38,1,MID)

func quarters(prison,v):
	bunk(10,prison)
	if prison:
		case_at(58,18,29,42,DARK)
		b(61,21,23,37,INK)
		for i in range(62,85,4):
			b(i,21,2,37,MID)
		b(60,35,24,2,EDGE)
		case_at(76,38,8,7,DARK)
		access(89,36)
		mark(99,20,"D",DARK,3)
		case_at(98,49,26,4,MID)
		b(101,53,2,6,DARK)
		b(119,53,2,6,DARK)
		oval(106+v*8,47,3,2,"b9bdab")
		cctv(119,13)
	else:
		bunk(88,prison)
		for x in [52,63]:
			locker(x,23,11,36,"656b53")
		case_at(76,49,11,11,"836245")
		b(80,44,1,6,MID)
		oval(80,43,4,2,"f3c376")
		glow(80,44,17,17,"ffbf66",0.48)
		board(15+v*80,14,23,14)
		case_at(34,54,10,6,"544a37")

func lift(v):
	b(18,0,104,77,"181d20")
	for x in [20,29,107,116]:
		pipe_v(x,0,77)
	for j in range(0,77,11):
		l(23,j,30,j+8,MID)
		l(110,j,118,j+8,MID)
	for x in [44,49,62,69,76,88,93]:
		b(x,0,1,77,"767568")
	for x in [31,102]:
		b(x,0,6,77,MID)
		b(x+2,0,2,77,"a2a292")
	b(34,57,72,8,INK)
	stripes(33,62,74,3)
	access(124,38)
	mark(6,22,"L",PAPER,2)
	cctv(12 if v else 124,12)

func cabin():
	start(68,49)
	case_at(0,0,68,49,"434a48")
	stripes(3,2,62,4)
	for x in [5,35]:
		case_at(x,8,28,38,"858e85")
		b(x+4,10,1,33,"abb6a9")
		case_at(x+9,13,10,17,"213132")
		for i in [11,14,17]:
			b(x+i,14,1,14,"605e52")
		b(x+2,41,24,2,DARK)
	b(26,7,16,2,"ffdc7f")
	return img

func corridor(k,v):
	for i in 2:
		b(0,18+i*4,140,3,DARK)
		b(0,18+i*4,140,1,EDGE if i==0 else "a77452")
	for x in [12,74,123]:
		b(x,16,3,11,MID)
		p(x+1,17,PAPER)
	pipe_v(19+v*84,7,50)
	var a=80-v*45
	case_at(a,26,24,10,"334b40")
	mark(a+3,29,{"hall":"A","safe_hall":"S","euclid_hall":"E","keter_hall":"K"}[k],PAPER)
	b(a+10,31,11,1,PAPER)
	l(a+17,28,a+20,31,PAPER)
	l(a+17,34,a+20,31,PAPER)
	case_at(35+v*42,26,21,8,DARK)
	for i in 3:
		b(37+v*42,28+i*2,17,1,EDGE)
	extinguisher(110-v*84)
	panel(57+v*13,36)
	cctv(29+v*81,13)

func vault(k,v):
	for x in [15,116]:
		pipe_v(x,14,44)
		access(x+5,40)
	case_at(39,15,62,44,"515550")
	for x in [41,71]:
		case_at(x,17,28,41,"757865")
		case_at(x+3,24,21,9,"2d3939")
		b(x+4,25,19,2,EDGE)
		b(x+6,44,17,3,DARK)
		if k!="safe":
			stripes(x+1,53,26,4)
		if k=="keter":
			for j in [19,38,49]:
				case_at(x,j,28,4,DARK)
	for i in range(4):
		b(26,21+i*4,7,1,MID)
	panel(102,34)
	cctv(19+v*92,12)
