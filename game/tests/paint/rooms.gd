extends "res://tests/paint/cells.gd"

const Paint = {
	"admin":["abb3ab","637678","8a938c"],
	"safe":["a6ac98","526f5c","81aa7a"],
	"euclid":["a0977a","675c42","ddac4f"],
	"keter":["6d6c61","373a38","a34436"]
}
var kind:String
var variant:int
var emergency:bool
var group:String

func build(k,v,alarm):
	kind=k
	group=k.trim_suffix("_hall")
	if group not in Paint:
		group={"500":"safe","914":"safe","012":"euclid","018":"euclid","871":"keter"}.get(k,"admin")
	variant=v
	emergency=alarm
	start(140,77,k.hash()+v*13)
	envelope()
	match k:
		"post": post(v)
		"gate": gate(v)
		"entry": entry(v)
		_: contained(k,v)
	light()
	return img

func envelope():
	var colors=Paint[group]
	var paint=Color(colors[0])
	if kind=="lab":
		paint=Color("dfded0")
	elif kind=="barracks":
		paint=Color("bbaa8e")
	elif kind=="012":
		paint=Color("353736")
	img.fill(Color(INK))
	b(0,7,140,51,paint)
	b(0,37,140,22,colors[1])
	b(0,34,140,3,colors[2])
	b(0,36,140,1,Color(colors[2]).darkened(0.3))
	if kind in ["lab","500","block","871"]:
		for x in range(0,140,7):
			b(x,12,1,45,paint.darkened(0.21))
		for y in range(12,57,6):
			b(0,y,140,1,paint.darkened(0.26))
	else:
		for x in range(8+variant*7,140,29):
			b(x,12,1,43,paint.darkened(0.35))
			for j in [17,31,49]:
				p(x+2,j,MID)
	for j in 290:
		var x=rnd(0,139)
		var y=rnd(9,56)
		b(x,y,rnd(1,2),1,img.get_pixel(x,y).darkened(rng.randf_range(0.02,0.17)))
	b(0,56,140,4,DARK)
	b(0,59,140,7,"73766c")
	for i in range(0,140,14):
		l(i,59,i-3,65,MID)
	b(0,62,140,1,EDGE)
	b(0,65,140,2,"b3ae97")
	b(0,67,140,1,"484e4d")
	b(0,70,140,5,"383b38")
	b(0,70,140,1,"585b54")
	for j in 50:
		b(rnd(0,139),rnd(71,74),rnd(1,3),1,"2e302e")
	for x in [9,122]:
		b(x,69,9,7,INK)
		for y in [70,73]:
			b(x+1,y,7,1,MID)
	for y in [1,5,9]:
		b(0,y,140,3,DARK)
		b(0,y,140,1,"716b5d" if y==5 else MID)
	for x in range(2,140,33):
		b(x,0,3,11,INK)
		b(x,2,2,7,"6a6960")
	cable(9+variant*21,7,66+variant*15,8,INK)
	cable(45,7,108,5,DARK)
	for x in [0,135]:
		b(x,7,5,25,DARK)
		b(x+1,9,3,22,"777970")
		b(x,31,5,29,"3b4240")
		b(x,32,5,1,INK)
		b(x,44,5,2,"252d2f")

func light():
	var hot=kind in ["barracks","post","914","871"]
	var loc=[32,106] if not variant else [22,92]
	if kind=="012":
		loc=[19]
	if kind=="914":
		loc=[36,102]
	var tint=Color("ffd491" if hot else "fff9cd" if group!="admin" else "efffff")
	if kind=="012":
		tint=Color("c9977f")
	for y in range(8,66):
		for x in 140:
			var c=img.get_pixel(x,y)
			var dx=abs(x-loc[0])
			if loc.size()>1:
				dx=mini(dx,abs(x-loc[1]))
			var falloff=maxf(0,1.0-float(dx)/(13+y*0.68))
			var intensity=falloff*maxf(0,1-(y-10)/75.0)
			var value=0.74+intensity*0.51
			if dx<11+y*0.36:
				value+=0.08
			if y<19:
				value-=maxf(0,0.37-(y-9)*0.043)
			if y>58:
				value+=0.1
			if emergency:
				value*=0.57
			var out=c*value
			out.a=1
			img.set_pixel(x,y,out.lerp(tint,intensity*0.10))
	for x in loc:
		case_at(x-12,9,24,4,DARK)
		b(x-10,11,20,2,MID if emergency else tint)
		if not emergency:
			glow(x,13,22,14,tint,0.33)
	for x in [6,128]:
		case_at(x,12,6,5,DARK)
		b(x+1,13,4,2,"f85034" if emergency else "743832")
		if emergency:
			glow(x+2,15,32,43,"e44720",0.57)
