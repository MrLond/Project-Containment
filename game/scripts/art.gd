extends RefCounted

const C = preload("res://data/config.gd")
# Wall, inset panel, trim, lamp, outline, UI.
const PALETTE = {
	"admin":["d6e8f4","98b8d3","478ace","f6ffff","486884","bee4ff"],
	"safe":["849b96","5b766d","41bd80","b2ffcf","2b4642","79e6a8"],
	"euclid":["79642e","483c21","e4aa27","ffe688","342b18","ffd05a"],
	"keter":["211b25","0d0f18","ba2537","ff5149","0b0c14","ff706b"]
}

func group_of(kind):
	var group = kind.trim_suffix("_hall")
	return group if group in C.CLASSES else "admin"

func accent(group):
	return Color(PALETTE[group][5])
const PATTERNS = {
"500":["..wwww..","..bbbb..",".wggggb.",".wrrrgb.",".wrwrgb.",".wrrrgb.",".wggggb.",".bbbbbb."],
"914":["...gggggggg...","..gyyyyyyyyg..",".ggbybbybbygg.","gybyyybyyybyyg","gyyybyyybyyyyg","gybyyybyyybyyg","gyybybybybyyyg","gyggggyggggyyg","gybggbybggbyyg","gybggbybggbyyg","gybggbybggbyyg","bbbbbbbbbbbbbb"],
"018":["..rrr..",".rworr.","rwoorrr","roorrrr","rrrrrrp",".rrrrp.","..ppp.."],
"012":[".wwwwgg.","wgggggwg","wrwrwwwg","wwrrwwwg","wgggggwg","wwwwrwwg","wrrwrwwg","wgggggwg","wwwwwwwg",".gggggg."],
"871":[".....r.....","....rrr....","..wwwwwww..",".wwrwwwrww.","woowowwooow","yyyyyyyyyyy","wwwwwwwwwww","oooooooyyyo","wwwwwwwwwww","ggggggggggg"]
}
const PAL = {"w":"e5f5ee","y":"e3ad5c","b":"14202d","g":"748697","r":"ef4644","o":"ff9758","p":"9c3e55"}
var tiles := {}
var stones := []
var sprites := {}
var img: Image

func box(x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c) if c is String else c)

func _init():
	for i in 8:
		stones.append(stone(42+i))
	for kind in C.ROOMS:
		tiles[kind] = tile(kind)
	for id in PATTERNS:
		var pattern = PATTERNS[id]
		img = Image.create_empty(pattern[0].length(),pattern.size(),false,Image.FORMAT_RGBA8)
		for y in pattern.size():
			for x in pattern[y].length():
				var ch = pattern[y][x]
				if ch in PAL:
					box(x,y,1,1,PAL[ch])
		sprites[id] = ImageTexture.create_from_image(img)
	for role in ["guard","d","science","mtf","raid"]:
		var frames = []
		for i in 4:
			frames.append(person(role,i))
		sprites[role] = frames

func person(role, frame):
	img = Image.create_empty(14,16,false,Image.FORMAT_RGBA8)
	var suit = {"guard":"547ec3","d":"f68839","science":"d3e4e6","mtf":"685e91","raid":"7c924f"}[role]
	var trim = {"guard":"75d8fe","d":"ffca7b","science":"ffffff","mtf":"b598ff","raid":"e2ef63"}[role]
	var gun = role in ["guard","mtf","raid"]
	var k = "0b121e"
	var y = 1 if frame == 1 else 0
	box(3,1+y,6,6,k)
	box(4,2+y,5,4,"dda07d")
	box(4,2+y,2,2,"8b5950")
	box(8,3+y,1,1,k)
	box(2,6+y,8,7-y,k)
	box(3,6+y,6,5,suit)
	box(4,6+y,1,4,trim)
	box(3,11,6,1,"283147")
	box(6,11,1,1,trim)
	for i in 2:
		var x = 3+i*4+(2*i-1)*(1 if frame == 1 else -1 if frame == 2 else 0)
		box(x,12,2,4,k)
		box(x,12,2,2,suit)
		box(x,15,3,1,k)
	if gun:
		box(3,y,6,2,suit)
		box(2,1+y,8,2,suit)
		box(3,1+y,4,1,trim)
		box(4,3+y,6,3,k)
		box(6,3+y,4,1,trim)
		box(4,7+y,5,3,"263448")
		box(5,7+y,2,1,trim)
		box(6,8+y,8,2,k)
		box(8,8+y,5,1,"708097")
		box(10,9+y,2,1,trim)
		box(4,8+y,3,2,suit)
	elif role == "science":
		box(3,y,5,2,"d6eaed")
		box(3,2+y,2,2,"8aa1ab")
		box(6,3+y,4,1,"65e6fa")
		box(6,6+y,1,5,"2a6982")
		box(3,11,3,2,suit)
		box(7,11,2,2,suit)
	else:
		box(4,1+y,4,1,"6e4937")
		box(6,8+y,2,2,"f4dec6")
	if frame == 3 and not gun:
		box(7,6,5,2,trim)
		box(11,4,2,4,"64e8cc")
	return ImageTexture.create_from_image(img)

func tile(k):
	img = Image.create_empty(80,44,false,Image.FORMAT_RGBA8)
	var group = group_of(k)
	var palette = PALETTE[group]
	var wall = Color(palette[0])
	var inset = Color(palette[1])
	var c = Color(palette[2])
	var light = Color(palette[3])
	var steel = Color(palette[4])
	img.fill(Color("0b131e"))
	box(1,1,78,40,steel)
	box(2,4,76,34,inset)
	for n in 5:
		var x = 3+15*n
		box(x,6,14,30,wall)
		box(x,6,14,1,wall.lightened(0.13))
		box(x+1,8,1,1,steel)
		box(x,27,14,9,inset)
		box(x,25,14,2,c)
	for x in [3,72]:
		box(x,5,5,32,steel)
		box(x+1,5,2,31,inset.lightened(0.12))
		box(x,19,4,2,c)
	for x in [11,56]:
		box(x,4,13,3,"132132")
		box(x+1,6,11,1,light)
		for n in 6:
			box(x-n,7+n,13+2*n,1,wall.lerp(light,0.54-n*0.085))
	box(1,37,78,2,wall.lerp(light,0.38))
	box(3,39,74,1,"263348")
	box(2,40,76,2,steel)
	box(4,2,72,1,c)
	box(6,40,12,1,c)
	if k in ["entry","gate","lift"]:
		for x in [25,39]:
			box(x,10,15,27,"0d1826")
			box(x+2,12,12,25,inset)
			box(x+3,14,11,1,light)
			box(x+3,17,9,6,"16232c")
			box(x+4,18,7,3,"65a6ad")
			box(x+2,30,12,3,c)
		for x in [22,54]:
			box(x,10,3,27,"111924")
			for n in 6:
				box(x,11+n*4,2,2,c)
		box(34,9,10,2,c)
		box(60,22,6,8,"0b1c2a")
		box(61,23,4,2,c)
		if k == "entry":
			box(28,10,23,17,"102232")
			for i in 3:
				box(31+i*4,13+i*3,4,3,c)
				box(31+i*4,23-i*3,4,3,c)
		if k == "gate":
			for i in 6:
				box(25+i*5,25,3,2,c)
				box(26+i*5,27,3,2,c)
		if k == "lift":
			for i in 4:
				box(13-i,17+i,1+2*i,1,c)
				box(13-i,27-i,1+2*i,1,c)
	elif k in ["safe","euclid","keter"]:
		var w = {"safe":1,"euclid":3,"keter":5}[k]
		box(16,11,48,25,steel)
		box(18,13,44,22,inset)
		box(20,14,40,2,c)
		for n in 3:
			box(21+n*14,17,10,14,inset.lerp(wall,0.26))
		for y in [17,22,27]:
			box(10,y,4,2,c)
			box(66,y,4,2,c)
		if k=="euclid":
			for x in range(20,60,5):
				box(x,14,2,2,steel)
		if k=="keter":
			box(7,7,2,30,c)
			box(71,7,2,30,c)
			box(24,16,32,2,"591b29")
		for x in [16,64-w]:
			box(x,10,w,27,c)
			box(x,15,1,19,light)
		box(27,34,26,3,"071622")
		box(28,33,24,1,light)
		for n in w:
			box(28+5*n,10,3,1,c)
	elif k in ["lab","post","control"]:
		for x in [10,29,53]:
			box(x,15,16,11,"0d1822")
			box(x+1,16,14,8,c.darkened(0.64))
			for n in 4:
				box(x+2+n*3,21-n%3,2,2+n%3,light)
			box(x,28,16,2,light)
			box(x+1,30,14,7,"172532")
			box(x+2,31,6,1,"476477")
		if k == "lab":
			box(45,19,7,9,"dae7f0")
			box(46,23,5,4,c)
		if k == "control":
			box(24,11,27,14,"101e27")
			for n in 6:
				box(26+n*4,17+n%3,3,2,c)
	else:
		for x in [10,48]:
			box(x,14,20,23,"142232")
			for y in [16,26]:
				box(x+1,y,18,8,"435464")
				box(x+1,y+5,18,2,c)
				box(x+2,y+3,4,2,"d4e4e3")
		if k == "hall" or k.ends_with("_hall"):
			box(9,12,62,24,wall)
			for y in [14,17,31]:
				box(9,y,62,2,"162432")
				box(9,y,62,1,inset)
			box(9,24,62,3,c)
			for x in [15,56]:
				for i in 4:
					box(x+i*2,21+i,2,1,light)
					box(x+i*2,28-i,2,1,light)
	return ImageTexture.create_from_image(img)

const GLYPHS = {
	"build":["...####..","..######.","...###.##","....#..##","...##....","..##.....",".##......","##.......","#........"],
	"staff":["...###...","...###...","##.###.##","##.....##","...###...","..#####..","#.#####.#","#.#####.#","..#####.."],
	"scp":["###...###","#.......#","#...#...#","...###...","..#####..","...###...","#...#...#","#.......#","###...###"],
	"finance":[".......##",".......##","....##.##","....##.##",".##.##.##",".##.##.##",".##.##.##",".........","#########"],
	"control":["....#....","...###...","..#####..","..##.##..",".###.###.",".#######.","####.####","#########","........."]
}

func glyph(key):
	img = Image.create_empty(22,18,false,Image.FORMAT_RGBA8)
	for y in 9:
		for x in 9:
			if GLYPHS[key][y][x]=="#":
				box(x*2,y*2,2,2,accent("euclid" if key=="finance" else "keter" if key=="control" else "admin"))
	return ImageTexture.create_from_image(img)

func stone(seed_value):
	var rand = RandomNumberGenerator.new()
	rand.seed = seed_value
	img = Image.create_empty(80,44,false,Image.FORMAT_RGBA8)
	img.fill(Color("0b141f"))
	for n in 58:
		var x = rand.randi_range(0,68)
		var y = rand.randi_range(0,40)
		box(x,y,rand.randi_range(3,12),rand.randi_range(1,4),"101c29" if n%2 else "0e1925")
	for i in 12:
		box(i*6,39-i*2,6,1,"142230")
	box(0,0,80,1,"162330")
	box(0,0,1,44,"162330")
	box(0,0,2,2,"425465")
	return ImageTexture.create_from_image(img)
