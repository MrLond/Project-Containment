extends RefCounted
const PRICES={"food":6,"medical":14,"technical":18,"research":24}
const GOODS={"food":"Питание","medical":"Медицина","technical":"Техника","research":"Наука"}
const SHOP_RATE=1.2
const BASE=12
const STORE=18
const DELAY=14
const REPORT=45
const FOCUS=["Штатный","Медицина","Наука","Транспорт"]

static func init(s):
	if not s.has("stock"):
		s.stock={"food":10.0,"medical":8.0,"technical":12.0,"research":6.0}
		s.freight={}
		s.priority_power=0
		s.air=0.0
		s.storage=BASE
		s.filed=0
		s.paper=0.0
		s.purchases=0

static func use(m,key,quantity,task):
	if not m.s.get("v2",false): return true
	var stock=m.s.stock
	if stock[key]+0.00001<quantity:
		task.reason="Нет поставки • "+GOODS[key]
		return false
	stock[key]=maxf(0,stock[key]-quantity)
	return true

static func tick(m):
	var s=m.s
	var facilities=m.ops.facilities
	s.storage=BASE
	for p in facilities.get("warehouse",[]):
		if p not in s.rooms or s.rooms[p].kind!="warehouse": continue
		s.storage+=STORE*m.capacity(s.rooms[p])
	var bonus=1+0.1*mini(3,facilities.get("server",[]).size())
	var pending=s.stats.acquired+s.get("completed",0)+s.stats.defended+s.get("built",0)
	if pending>s.filed and s.admin_work:
		s.paper+=bonus*s.admin_work
		if s.paper>=8:
			s.filed+=1
			s.paper=0.0
			m.Ledger.post(m,REPORT,"Отчёт AD",s.filed)
			m.ops.log_event(m,"AD • принят отчёт +$%d"%REPORT)
	if s.get("alpha",false):
		var filters={}
		for p in facilities.get("vent",[]):
			if p in s.rooms: filters[s.rooms[p].zone]=true
		var highest=0.0
		for p in m.cells:
			var r=s.rooms[p]
			r.filtered=r.zone in filters or (0 in filters and not m.blocked(p))
			r.dirt=clampf(r.get("dirt",0.0)+0.04+int(r.broken)*0.45,0,100)
			r.air=clampf(r.get("air",0.0)+(1 if not r.filtered else -2)+int(p in m.danger)*3,0,100)
			highest=maxf(highest,r.air)
		s.air=highest
		for a in s.people:
			var room=s.rooms[a.pos]
			if room.air>40 or room.dirt>70: a.stress=minf(100,a.stress+0.7)
	var load=s.residents+s.events.size()*12-8-20*facilities.get("vent",[]).size()
	if not s.get("alpha",false): s.air=clampf(s.air+clampf(load*0.04,-1,1),0,100)
	if s.air>40 and not s.get("alpha",false):
		for a in s.people: a.stress=minf(100,a.stress+s.air/200)
	for key in s.stock:
		var amount=s.stock[key]
		if key in s.freight:
			var order=s.freight[key]
			if s.time>=order.due and not s.raiders:
				var delivered=minf(order.units,maxf(0,s.storage-amount))
				s.stock[key]+=delivered
				order.units-=delivered
				if order.units<=0: s.freight.erase(key)
		elif amount<=s.storage*0.4:
			var units=mini(12,floori(s.storage-amount))
			var price=units*PRICES[key]
			if price>s.cash and not m.unlimited: continue
			if not m.unlimited:
				m.Ledger.post(m,-price,"Запасы",key)
				s.purchases+=price
			s.freight[key]={"units":float(units),"due":s.time+DELAY*(0.5 if "loading" in s.get("surface",{}) else 1.0)}

static func info(s):
	var lines=["","Снабжение   /   склад %d"%s.storage]
	for key in GOODS:
		var tail=""
		if key in s.freight: tail="   +%d через %d с"%[s.freight[key].units,maxi(0,ceili(s.freight[key].due-s.time))]
		elif s.stock[key]<1: tail="   нет средств"
		lines.append("%s  %.1f%s"%[GOODS[key],s.stock[key],tail])
	lines.append("Закупки $%d  •  отчёты AD %d\nЗагрязнение воздуха %.0f%%"%[s.purchases,s.filed,s.air])
	return "\n".join(lines)
