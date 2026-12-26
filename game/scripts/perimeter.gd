extends RefCounted
const UPGRADES={
	"checkpoint":["КПП",1300,"Дополнительная проверка при побеге"],
	"fence":["Ограждение",1800,"Задерживает штурм на 3 с"],
	"towers":["Вышки",3200,"Раннее оповещение за 5 с"],
	"loading":["Погрузочная зона",2400,"Доставка запасов вдвое быстрее"],
	"pad":["Вертолётная площадка",4600,"МОГ прибывает за 5 с"]
}

static func buy(m,key):
	if key not in UPGRADES or key in m.s.surface: return "Недоступно"
	var fee=UPGRADES[key][1]
	if not m.unlimited and fee>m.s.cash: return "Недостаточно средств"
	m.s.surface[key]=true
	if not m.unlimited: m.Ledger.post(m,-fee,"Поверхность",key)
	m.ops.log_event(m,"Поверхность • "+UPGRADES[key][0])
	return ""

static func draw(v,roof):
	var s=v.sim.s
	var upgrades=s.surface
	var base=Vector2(0,roof-30)
	if "pad" in upgrades:
		v.block(base,219,-6,137,7,Color("3e4243"))
		v.block(base,218,-7,139,2,Color("beb186"))
		for x in [224,346]:
			v.block(base,x,-13,4,6,Color("c75f42"))
		v.draw_string(ThemeDB.fallback_font,base+Vector2(277,-10),"H",0,-1,23,Color("ddd7b6"))
	if "loading" in upgrades:
		for x in [78,110,142]:
			v.block(base,x,-21,31,21,Color("363b39"))
			for i in 6: v.block(base,x+2+i*5,-20,3,17,Color("8d7752"))
		if s.freight:
			v.block(base,109,-39,32,17,Color("ac8354"))
	if "checkpoint" in upgrades:
		v.block(base,-139,-33,42,33,Color("59605e"))
		v.block(base,-143,-35,50,4,Color("2f383a"))
		v.block(base,-135,-28,32,11,Color("aec4b8"))
		v.block(base,-128,-13,61,3,Color("dbceba"))
		for i in 5: v.block(base,-126+i*12,-13,6,3,Color("b74838"))
	if "fence" in upgrades:
		for i in 12:
			v.block(base,-323+i*16,-25,2,25,Color("394042"))
		for i in 4: v.block(base,-323,-23+i*5,178,1,Color("596260"))
	if "towers" in upgrades:
		for x in [-345,-193]:
			for dx in [-11,11]: v.block(base,x+dx,-51,4,51,Color("444947"))
			for i in 4:
				v.draw_line(base+Vector2(x-9,-i*12),base+Vector2(x+12,-12-i*12),Color("4c5351"),2)
			v.block(base,x-19,-73,40,23,Color("485151"))
			v.block(base,x-16,-69,34,9,Color("bba983"))
			v.block(base,x-23,-76,48,4,Color("303a3e"))
			v.block(base,x,-85,2,10,Color("384545"))
			v.block(base,x,-86,3,3,Color("d17d5a"))

