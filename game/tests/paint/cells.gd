extends "res://tests/paint/interiors.gd"

func contained(k,v):
	match k:
		"914": clockwork()
		"012": manuscript()
		"018": tank()
		"500": pharmacy()
		"871": bakery()
		_: interior(k,v)

func clockwork():
	shadow(12,59,114)
	for i in 3:
		var y=16+i*4
		b(25,y,87,4,"4e342c")
		b(27,y,83,2,"bd7747")
		b(28,y,81,1,"fac381")
		for x in [32,56,85,101]:
			case_at(x,y-1,4,5,"9e6d44")
	case_at(38,23,63,36,"4e382e")
	for x in [12,95]:
		case_at(x,19,33,41,"624734")
		case_at(x+3,23,27,34,"b2763c")
		case_at(x+6,25,21,32,"282426")
		for i in 4:
			b(x+7+i*5,27,4,29,"392d24")
		b(x+8,28,17,1,"815337")
		b(x+8,54,17,2,BRASS)
		for a in [x+3,x+28]:
			b(a,24,2,32,"d0934c")
			for y in range(25,57,6):
				p(a,y,PAPER)
		b(x+5,18,23,7,"382f24")
		mark(x+11,19,"IN" if x==12 else "OUT","f3cd84")
	for x in [46,88]:
		case_at(x,20,6,39,"976038")
	for x in [56,81]:
		oval(x,33,9,9,"251e19")
	case_at(57,42,26,16,"b8814a")
	oval(70,50,6,6,"33281e")
	oval(70,50,4,4,"d2b37a")
	l(70,50,73,47,INK)
	for i in 5:
		p(60+i*5,44,PAPER)
	l(70,40,70,25,"e5bd74")
	for x in [66,74]:
		oval(x,26,4,3,"e7ba6b")
		oval(x,26,2,1,"453122")

func wheel(step):
	start(19,19)
	for i in 12:
		var t=(i+step/4.0)*TAU/12
		b(roundi(8+8*cos(t)),roundi(8+8*sin(t)),3,3,"c58d4b")
	oval(9,9,7,7,"e8b866")
	oval(9,9,5,5,"3b2b22")
	for i in 6:
		var t=(i+step/4.0)*TAU/6
		l(9,9,9+6*cos(t),9+6*sin(t),BRASS)
	oval(9,9,2,2,PAPER)
	p(9,9,INK)
	return img

func manuscript():
	b(31,11,78,49,"1a2021")
	for i in range(32,109,7):
		b(i,12,1,44,"383839")
	for x in [32,103]:
		pipe_v(x,11,47)
		stripes(x-2,49,8,7)
	case_at(43,10,54,6,DARK)
	for x in [52,86]:
		b(x,15,2,12,EDGE)
		b(x-2,19,6,4,MID)
		l(x,16,69,34,MID)
	case_at(48,26,44,21,MID)
	case_at(51,29,38,15,"282e30")
	for x in [50,87]:
		case_at(x,25,4,23,EDGE)
	b(57,31,26,11,"151a1e")
	for i in 4:
		b(59,33+i*2,22,1,"393735")
	oval(70,59,22,2,INK)
	desk(6,23)
	monitor(8,33,18,14)
	cctv(100,15)
	panel(117,32)
	b(112,16,18,9,"54272a")
	mark(115,18,"IR","e99b78")

func tank():
	shadow(17,58,98)
	for i in [13,19,112]:
		pipe_v(i,15,43)
	case_at(24,16,83,42,"64716e")
	case_at(28,19,75,35,"253733")
	for i in 30:
		b(30,21+i,71,1,Color("8da994").lerp(Color("214b44"),floor(i/4.0)/7))
	for n in 43:
		p(rnd(31,99),rnd(22,50),"b4cbab")
	b(30,21,71,2,"bfd4b3")
	for x in [35,87]:
		l(x,24,x-5,34,"b6c8ab")
		l(x+4,24,x,31,"9db797")
	case_at(49,25,33,24,DARK)
	case_at(51,27,29,20,"cfbc91")
	case_at(54,29,23,16,"394947")
	for x in [54,73]:
		for i in 3:
			b(x,32+i*4,4,2,"b8bdb0")
	for x in [25,102]:
		for i in 7:
			b(x,20+5*i,2,2,PAPER)
	stripes(29,55,72,3)
	panel(120,30)
	oval(122,21,5,5,INK)
	oval(122,21,4,4,PAPER)
	l(122,22,125,19,RED)

func pharmacy():
	for x in [9,20,103,114]:
		locker(x,19,11,40,"87978f")
	shadow(38,58,57)
	case_at(37,16,61,43,"596965")
	case_at(40,19,55,37,"233030")
	case_at(43,22,29,31,"6d7f78")
	b(46,27,23,21,"1e2d2b")
	for j in [30,45]:
		b(47,j,21,1,"93af95")
	case_at(72,21,21,33,"838982")
	oval(82,36,8,8,INK)
	oval(82,36,6,6,"70807d")
	for i in 4:
		var t=i*PI/2+0.5
		l(82,36,82+6*cos(t),36+6*sin(t),DARK)
	oval(82,36,2,2,EDGE)
	case_at(30,30,7,12,DARK)
	for j in 3:
		for i in 2:
			p(32+2*i,35+j*2,PAPER)
	b(32,32,3,1,"b0d66b")
	b(54,16,8,8,PAPER)
	b(57,17,2,6,RED)
	b(55,19,6,2,RED)
	cctv(89,12)

func bakery():
	for x in [14,94]:
		case_at(x,16,29,22,"262b28")
		for n in range(0,20,5):
			b(x+3,18+n,22,2,"61615a")
		case_at(x+7,39,14,20,MID)
		monitor(x+7,40,14,10,0)
		b(x+10,52,8,1,RED)
		b(x+11,55,3,1,WARN)
	shadow(46,59,47)
	for x in [49,84]:
		case_at(x,45,6,15,"875639")
		b(x-2,57,10,3,"393839")
	b(45,42,50,5,"67442c")
	b(45,42,50,2,"d2965e")
	oval(70,41,17,2,"bfc5bf")
	oval(70,40,14,1,MID)
	cctv(40,14)
	cctv(87,14)
	case_at(53,16,33,10,"4c2824")
	mark(57,19,"K-871","f6cf96")
