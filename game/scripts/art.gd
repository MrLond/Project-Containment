extends "res://scripts/atlas.gd"

const GLYPHS = {
	"research":["..#####..","...#.#...","...#.#...","..#...#..","..#####..",".#######.",".##.####.","#########",".#######."],
	"layers":["....#....","..#####..","#########","..#####..","#...#...#","..#####..","#...#...#","..#####..","....#...."],
	"hp":["...###...","...###...","...###...","#########","#########","#########","...###...","...###...","...###..."],
	"hunger":["#.#.#...#","#.#.#..##","#.#.#..##","#####..##",".###...##","..#.....#","..#.....#","..#.....#","..#.....#"],
	"fatigue":["...######","......##.",".....##..","....##...","...######","#####....","...#.....",".#.......","#####...."],
	"stress":["....#....","...##....","..##.....",".######..","....##...","...##....","..##.....",".##......",".#......."],
	"hygiene":["....#....","...###...","...###...","..#####..",".#######.",".##.####.",".###.###.","..#####..","...###..."],
	"build":["...####..","..######.","...###.##","....#..##","...##....","..##.....",".##......","##.......","#........"],
	"staff":["...###...","...###...","##.###.##","##.....##","...###...","..#####..","#.#####.#","#.#####.#","..#####.."],
	"scp":["###...###","#.......#","#...#...#","...###...","..#####..","...###...","#...#...#","#.......#","###...###"],
	"finance":[".......##",".......##","....##.##","....##.##",".##.##.##",".##.##.##",".##.##.##",".........","#########"],
	"control":["....#....","...###...","..#####..","..##.##..",".###.###.",".#######.","####.####","#########","........."]
}


const PAPER = Color("e1d8bd")
var tiles = {}
var actors = {}
var details = preload("res://assets/equipment.png")
var terrain = [preload("res://assets/strata0.png"),preload("res://assets/strata1.png")]
var sky = [preload("res://assets/horizon0.png"),preload("res://assets/horizon1.png")]

func _init():
	super()
	for kind in ROOMS:
		tiles[kind] = frames[kind][0]
	for kind in preload("res://data/core.gd").SKINS:
		frames[kind]=frames[preload("res://data/core.gd").SKINS[kind]]
		tiles[kind]=frames[kind][0]
	for role in ["guard","mtf","raid","science","d","doctor","engineer"]:
		actors[role]=actors.size()
	actors.merge({"rapid":1,"admin":3,"service":6,"keeper":0})

func glyph(key):
	var img = Image.create_empty(22,18,false,Image.FORMAT_RGBA8)
	for y in 9:
		for x in 9:
			if GLYPHS[key][y][x]=="#":
				img.fill_rect(Rect2i(x*2,y*2,2,2),PAPER)
	return ImageTexture.create_from_image(img)

func accent(group):
	return Color({"admin":"e1decc","safe":"a6c5a1","euclid":"ddbc74","keter":"e48978"}[group])
