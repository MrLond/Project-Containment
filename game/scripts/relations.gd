extends RefCounted
const PERIOD=120
const WINDOW=65
const HANDOVER=10
const PENALTY=28
const PREMIUM=1.4
const SALE=1.15
const COOLDOWN=180

static func init(s):
	s.merge({"market":0,"deals":{},"sales":{},"credited":{},"trace":[],"news":{},"next_contact":0.0})

static func price(m,id,sell):
	return roundi(m.C.OBJECTS[id][2]*(SALE if sell else PREMIUM))

static func buy(m,id):
	var s=m.s
	if s.market<=s.time or id in s.deals or id in s.sales or m.locate(id)!=m.NONE: return "Предложение недоступно"
	if s.orders.get(id,{}).get("accepted",false): return "Уже заказано у Фонда"
	s.deals[id]=true
	return ""

static func sell(m,id):
	var s=m.s
	if s.market<=s.time or m.locate(id)==m.NONE or id in s.sales or id in s.credited and s.credited[id]=="sold": return "Передача недоступна"
	if id in s.events or id in s.stolen or id==s.study.get("id") or s.raiders: return "Объект занят"
	s.sales[id]=s.time+HANDOVER
	return ""

static func signal_event(m,org):
	var s=m.s
	match org:
		"SH":
			if m.locate("012")==m.NONE and m.locate("914")==m.NONE: return false
			s.temporary=maxf(0,s.temporary-3)
			m.ops.log_event(m,"SH • получены сведения о наблюдателях, известность −3")
		"GOC":
			if s.loss<20 and s.recovery<=0: return false
			if s.recovery>0:
				s.stock.technical=minf(s.storage,s.stock.technical+6)
				m.ops.log_event(m,"GOC • аварийная помощь технической службе")
			else: m.ops.log_event(m,"GOC • предупреждение о затяжном инциденте")
		"CI":
			if s.recovery>0 or m.Raid.launch(m): return false
		_: return false
	s.news[org]=s.time
	s.next_contact=s.time+COOLDOWN
	return true

static func update(m):
	var s=m.s
	if int(s.time)%PERIOD==0:
		s.market=s.time+WINDOW
		m.ops.log_event(m,"Procurement • открыт каталог MC&D")
		if s.violations: m.ops.log_event(m,"EC • необоснованные потери D • %d"%s.violations)
		if s.next_contact<=s.time and not s.raiders:
			if not signal_event(m,"GOC"):
				if m.rng.randf()<0.1+m.Intel.exposure(s)/200: signal_event(m,"CI")
				else: signal_event(m,"SH")
	for id in s.deals.keys():
		var amount=price(m,id,false)
		if not m.unlimited and s.cash<amount: continue
		if not m.acquire(id):
			if not m.unlimited: s.cash-=amount-m.C.OBJECTS[id][2]
			s.orders.erase(id)
			s.deals.erase(id)
			if id not in s.credited:
				s.trust=mini(100,s.trust+3)
				s.credited[id]="placed"
			s.temporary+=4
			m.ops.log_event(m,"MC&D • размещён SCP-"+id)
	for id in s.sales.keys():
		var p=m.locate(id)
		if p==m.NONE:
			s.sales.erase(id)
			continue
		if s.time<s.sales[id] or m.blocked(p) or s.raiders or s.alert or id in s.events or id in s.stolen or s.study.get("id")==id: continue
		var r=s.rooms[p]
		r.scp=""
		r.fault=""
		s.sales.erase(id)
		s.credited[id]="sold"
		s.cash+=price(m,id,true)
		s.temporary+=12
		s.trace.append(s.time+m.rng.randi_range(22,52))
		m.ops.log_event(m,"MC&D • передан SCP-"+id)
		m.account()
	for due in s.trace.duplicate():
		if s.time<due: continue
		s.trace.erase(due)
		if s.people.any(func(a): return a.role=="isd" and a.working) or m.rng.randf()<0.7:
			s.trust=maxi(0,s.trust-PENALTY)
			m.ops.log_event(m,"O5 • вскрыта незаконная передача, доверие −%d"%PENALTY)
