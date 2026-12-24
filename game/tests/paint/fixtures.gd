extends "res://tests/paint/pixel.gd"

func shadow(x,y,w):
	oval(x+int(w/2.0),y,int(w/2.0)+2,2,"353732")
	b(x,y-1,w,2,INK)

func desk(x,w,wood=false):
	shadow(x,59,w)
	b(x+1,49,w-2,10,DARK)
	b(x+2,50,w-4,5,"66523d" if wood else "525b59")
	b(x+3,50,9,10,INK)
	for y in [50,54]:
		case_at(x+4,y,8,4,"796754" if wood else EDGE)
		b(x+7,y+1,2,1,DARK)
	b(x+w-4,49,2,11,MID)
	b(x,47,w,3,INK)
	b(x,47,w,1,"d4ad72" if wood else "b8c2ba")
	b(x,48,w,1,"8c633e" if wood else EDGE)

func chair(x):
	shadow(x,61,9)
	b(x+3,53,2,7,DARK)
	b(x,59,9,1,INK)
	for i in [0,7]:
		b(x+i,60,2,2,INK)
	b(x,52,10,2,INK)
	b(x+1,52,8,1,"685443")
	b(x+1,47,1,5,INK)
	case_at(x-1,43,8,7,"56483b")

func monitor(x,y,w,h,mode=0):
	case_at(x,y,w,h,"62645e" if mode!=1 else "bab394")
	b(x+1,y+2,w-2,h-3,INK)
	var screen = ["44615a","385256","647565","2e4541"][mode]
	b(x+2,y+2,w-4,h-4,screen)
	if mode==0:
		l(x+2,y+2,x+int(w/2.0),y+h-3,"89b8a1")
		l(x+w-3,y+3,x+int(w/2.0),y+h-3,"a4bca1")
		b(x+4,y+3,2,2,"253e34")
	else:
		for j in range(3,h-2,2):
			b(x+3,y+j,rnd(2,w-6),1,"a1cfb1" if mode!=2 else "dcc783")
	p(x+w-2,y+h-1,"96ec77")
	glow(x+int(w/2.0),y+int(h/2.0),w,h,"95dfaa",0.17)

func pc(x):
	b(x+2,43,10,4,"776e5c")
	monitor(x,34,14,11,1)
	b(x+1,46,15,1,PAPER)
	case_at(x+15,35,6,12,"9d9a83")
	b(x+16,38,4,1,INK)
	p(x+18,43,"ffb420")

func locker(x,y,w,h,c=MID):
	shadow(x,y+h,w)
	case_at(x,y,w,h,c)
	for n in range(3,8,2):
		b(x+3,y+n,w-6,1,DARK)
	b(x+2,y+11,4,2,PAPER)
	b(x+w-4,y+int(h/2.0),2,4,INK)
	b(x+w-4,y+int(h/2.0),1,3,EDGE)

func board(x,y,w,h):
	case_at(x,y,w,h,"85694b")
	for i in 8:
		var a=x+rnd(2,w-8)
		var d=y+rnd(2,h-9)
		b(a,d,5,6,["e9e3ce","cdc2a3","acaf98"][i%3])
		b(a+1,d+2,3,1,"8f8773")
		p(a+2,d,RED)

func radio(x):
	case_at(x,39,7,8,DARK)
	b(x+1,33,1,7,INK)
	for y in [43,45]:
		b(x+1,y,5,1,EDGE)
	b(x+2,41,3,1,"e6a054")

func extinguisher(x):
	b(x-1,49,2,8,INK)
	l(x,49,x+4,46,INK)
	b(x+2,46,4,13,"832c23")
	b(x+3,48,3,10,"d14e32")
	b(x+3,49,1,8,"ff9660")
	b(x+2,51,4,3,PAPER)
	b(x+1,45,6,2,INK)
	b(x+3,41,2,4,INK)
	b(x+1,42,6,1,DARK)
	b(x+1,35,6,5,"ba4331")
	b(x+3,36,2,3,PAPER)

func cctv(x,y):
	b(x,y,2,5,INK)
	l(x-4,y+1,x,y+5,INK)
	for i in 4:
		l(x-4,y+2+i,x+4,y+4+i,[INK,"d1cebb","93988c",DARK][i])
	b(x+3,y+5,3,3,INK)
	p(x+5,y+6,"d35c40")

func panel(x,y):
	case_at(x,y,10,15,"77796c")
	case_at(x+2,y+3,6,5,"d8c897")
	l(x+4,y+6,x+6,y+4,DARK)
	b(x+2,y+10,2,2,RED)
	b(x+6,y+10,2,2,"94bd70")

func pipe_v(x,y,h):
	b(x,y,4,h,INK)
	b(x+1,y,2,h,"797d70")
	b(x+1,y,1,h,"a8a798")
	for j in range(y+3,y+h,12):
		b(x-1,j,6,2,DARK)
		b(x,j,4,1,EDGE)

func access(x,y):
	case_at(x,y,5,8,DARK)
	b(x+1,y+2,3,1,"aeda71")
	b(x+1,y+4,3,1,INK)

func post(v):
	var x=12+v*22
	board(79-v*66,19,23,17)
	case_at(x,18,44,21,DARK)
	for i in 3:
		for j in 2:
			monitor(x+2+13*i,19+9*j,13,9,0 if i!=2 else 3)
	desk(9,65,true)
	radio(12+v*40)
	b(24,44,17,3,"342e28")
	for i in 6:
		b(25+i*2,45,1,1,PAPER)
	b(61,43,4,4,"b8b2a1")
	chair(42-v*15)
	shadow(106,59,23)
	case_at(105,20,23,40,MID)
	b(107,23,19,32,INK)
	for i in 3:
		var u=108+i*6
		l(u+1,28,u+4,47,"797968")
		b(u+1,25,1,8,"929991")
		b(u+1,35,3,10,"454b46")
		b(u+4,38,2,4,"746347")
		b(u+2,45,3,8,"73533b")
	for j in [32,44]:
		b(107,j,19,1,EDGE)
	case_at(79,44,21,15,"61675c")
	mark(83,48,"07",PAPER)
	cctv(94,13)

func entry(v):
	b(11,19,50,41,"4e5e5a")
	case_at(13,20,46,24,"80978e")
	for i in 3:
		b(15+i*14,22,12,20,"263a3c")
		b(16+i*14,23,11,10,"48605c")
		l(17+i*14,24,24+i*14,31,"778c7f")
		b(19+i*14,37,8,4,"b4a785")
	desk(10,52)
	pc(20)
	radio(47)
	case_at(68,17,26,43,MID)
	b(70,19,22,40,"33423e")
	b(72,21,18,14,"1a2429")
	for i in 4:
		b(74+i*4,22,1,12,"697776")
	b(85,42,6,1,PAPER)
	access(96,36)
	mark(104,21,"07","434a46",3)
	for x in [57,103]:
		case_at(x,44,5,17,"727976")
		l(x+2,47,x+11,55,DARK)
		l(x+2,47,x-3,53,INK)
		b(x+1,45,3,1,"86cb77")
	extinguisher(122)
	cctv(63 if v else 103,12)

func gate(v):
	for i in [17,22,113]:
		pipe_v(i,14,45)
	for x in [29,97]:
		case_at(x,14,14,46,"434d4c")
		stripes(x+3,17,8,41)
		b(x+3,23,8,4,DARK)
		b(x+3,47,8,4,DARK)
	b(43,15,54,46,INK)
	b(47,20,46,39,"333c3b")
	for x in [47,83]:
		case_at(x,20,10,40,"74796a")
		for j in [25,47]:
			case_at(x-2,j,14,7,MID)
			b(x+2,j+2,6,2,INK)
	b(57,21,26,38,"172023")
	for x in [58,78]:
		b(x,24,4,33,"293635")
	stripes(43,59,54,3)
	case_at(44,13,52,7,MID)
	b(61,14,18,4,INK)
	b(64,15,12,2,"acc888")
	panel(118 if v else 5,29)
	access(99,35)
	cctv(37,12)
