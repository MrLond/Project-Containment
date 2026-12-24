extends RefCounted

var img: Image
var rng = RandomNumberGenerator.new()
const INK = "171d20"
const DARK = "293134"
const MID = "515c5b"
const EDGE = "88908a"
const PAPER = "dbd1ae"
const BRASS = "bf8b53"
const WARN = "dcac4a"
const RED = "a74231"
const LAMP = "fff8d5"

func start(w,h,seed_value=0):
	img=Image.create_empty(w,h,false,Image.FORMAT_RGBA8)
	rng.seed=seed_value

func rnd(a,b):
	return rng.randi_range(a,b)

func col(c):
	return Color(c) if c is String else c

func b(x,y,w,h,c):
	if w>0 and h>0:
		img.fill_rect(Rect2i(x,y,w,h),col(c))

func p(x,y,c):
	if x>=0 and y>=0 and x<img.get_width() and y<img.get_height():
		img.set_pixel(x,y,col(c))

func l(x,y,u,v,c):
	var n=maxi(1,maxi(abs(int(u-x)),abs(int(v-y))))
	for j in n+1:
		var t=float(j)/n
		p(roundi(lerpf(x,u,t)),roundi(lerpf(y,v,t)),c)

func oval(x,y,rx,ry,c):
	for j in range(-ry,ry+1):
		var r=roundi(rx*sqrt(1.0-pow(j/(ry+0.25),2)))
		b(x-r,y+j,2*r+1,1,c)

func case_at(x,y,w,h,c,edge=INK):
	b(x,y,w,h,edge)
	b(x+1,y+1,w-2,h-2,c)
	b(x+1,y+1,w-2,1,col(c).lightened(0.23))
	b(x+1,y+h-2,w-2,1,col(c).darkened(0.28))

func stripes(x,y,w,h):
	b(x,y,w,h,INK)
	for i in w:
		for j in h:
			if (i+j)%8<4:
				p(x+i,y+j,WARN)

func glow(x,y,rx,ry,c,a):
	var tint=col(c)
	for j in range(maxi(0,y-ry),mini(img.get_height(),y+ry+1)):
		for i in range(maxi(0,x-rx),mini(img.get_width(),x+rx+1)):
			var f=1-pow(float(i-x)/rx,2)-pow(float(j-y)/ry,2)
			if f>0:
				img.set_pixel(i,j,img.get_pixel(i,j).lerp(tint,f*f*a))

const FONT = {
	"0":"75557","1":"26227","2":"71747","3":"71717","4":"55711","5":"74717","6":"74757","7":"71122","8":"75757","9":"75717",
	"A":"25755","B":"65656","C":"74447","D":"65556","E":"74647","F":"74644","G":"74557","H":"55755","I":"72227","K":"55655",
	"L":"44447","M":"57755","N":"67755","O":"75557","P":"75744","R":"75655","S":"74717","T":"72222","U":"55557","V":"55552","X":"55255","-":"00700"
}

func mark(x,y,s,c,scale=1):
	for letter in s:
		var rows=FONT.get(letter,"00000")
		for j in 5:
			for i in 3:
				if int(rows[j]) & (4>>i):
					b(x+i*scale,y+j*scale,scale,scale,c)
		x+=4*scale

func cable(x,y,end,depth,c):
	for i in range(x,end+1):
		p(i,y+roundi(depth*sin(PI*(i-x)/float(end-x))),c)
