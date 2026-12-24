extends RefCounted

# A continuous pixel strip anchored at the checkpoint. The road is at y=0.
const HALF = 1400
const SKY = 140
var img: Image
var texture: ImageTexture
var random := RandomNumberGenerator.new()

func box(x:int,y:int,w:int,h:int,c):
	img.fill_rect(Rect2i(x+HALF,y+SKY,w,h),Color(c) if c is String else c)

func _init():
	random.seed = 7044
	img = Image.create_empty(HALF*2,SKY+22,false,Image.FORMAT_RGBA8)
	for y in range(-SKY,0,3):
		var value = smoothstep(-105.0,0.0,float(y))
		box(-HALF,y,HALF*2,3,Color("101c35").lerp(Color("7bb2c9"),value))
	for i in 640:
		box(random.randi_range(-1399,1399),random.randi_range(-136,-22),1,1,"a6cbdc")
	for i in range(-10,11):
		var radius = roundi(sqrt(106-i*i))
		box(86-radius,-39+i,2*radius,1,"d9eff6")
	for i in 160:
		box(random.randi_range(-1399,1340),random.randi_range(-66,-20),random.randi_range(10,58),1,"507490")
	for layer in 2:
		for x in range(-HALF,HALF,2):
			var h = roundi(23+8*sin(x*0.042+layer*4)+3*sin(x*0.107)+2*sin(x*0.18)-layer*8)
			box(x,-h,2,h,"3d617c" if layer==0 else "28445f")
	for x in range(-HALF+6,HALF-6,5):
		var h = random.randi_range(11,26)
		for y in range(0,h,2):
			var w = floori(y*0.22)
			box(x-w,-h+y,1+w*2,2,"182f44")
	box(-HALF,-6,HALF*2,6,"162839")
	for x in range(-HALF,HALF,20):
		box(x,-12,1,11,"0c1b29")
		box(x,-12,20,1,"182736")
		box(x,-8,20,1,"182736")
		box(x,-3,20,1,"45637a")
	for x in range(-1320,1380,160):
		lamp(x)
	for x in [-128,-520,148,540]:
		tower(x)
	checkpoint()
	box(-HALF,0,HALF*2,22,"0b1421")
	box(-HALF,0,HALF*2,2,"9db2bb")
	box(-HALF,2,HALF*2,4,"485b68")
	box(-HALF,6,HALF*2,2,"202f40")
	for x in range(-HALF,HALF,12):
		box(x,3,6,1,"e5c27b")
	for x in [-27,22]:
		box(x,0,5,21,"3c5064")
		box(x+1,0,1,20,"718497")
	for x in [-19,15]:
		box(x,8,4,1,"72d9ff")
	texture = ImageTexture.create_from_image(img)
	img = null

func lamp(x):
	box(x,-26,2,26,"0c1724")
	box(x,-27,10,2,"122236")
	box(x+3,-25,7,1,"ffdfa0")
	for i in 8:
		box(x+4-i,-24+i,5+i*2,1,Color("738ca0").lerp(Color("213b50"),i/8.0))

func tower(x):
	for dx in [-7,6]:
		box(x+dx,-28,3,28,"112133")
	for i in 12:
		box(x-5+i,-27+2*i,2,3,"142738")
		box(x+5-i,-27+2*i,2,3,"142738")
	box(x-11,-34,23,10,"0e1828")
	box(x-13,-36,27,2,"6d8392")
	box(x-3,-43,1,8,"112033")
	box(x-4,-44,3,2,"fe685c")
	for dx in [-8,-2,4]:
		box(x+dx,-33,5,5,"f0bf79")
		box(x+dx,-31,5,3,"a57856")
	box(x-12,-26,25,2,"405569")

func checkpoint():
	box(-34,-21,68,21,"152333")
	box(-32,-20,64,20,"6c8191")
	box(-36,-23,72,3,"283c4d")
	box(-35,-24,70,1,"b0c5d1")
	box(-16,-28,32,5,"30495c")
	for x in [-30,18]:
		box(x,-16,12,16,"3d566d")
		box(x+1,-14,10,6,"133047")
		box(x+2,-13,8,4,"8ce2f9")
		box(x+5,-13,1,4,"334b5b")
	box(-15,-19,30,19,"0b1725")
	for x in [-12,1]:
		box(x,-16,11,16,"3a5265")
		for i in 4:
			box(x,-15+i*4,11,1,"536d80")
	box(-9,-19,18,1,"b2f3ff")
	for x in [-16,14]:
		for i in 4:
			box(x,-16+i*4,2,2,"ffd272")
	for x in [-46,43]:
		box(x,-9,4,9,"17293b")
		box(x,-10,4,2,"ff6e54")
		box(x,-5,4,2,"e6ce86")
	box(20,-43,1,20,"17293b")
	box(14,-36,13,1,"17293b")
	box(16,-40,9,1,"17293b")
	box(19,-44,3,2,"fe685c")
