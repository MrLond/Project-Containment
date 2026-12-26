extends SceneTree
const Save=preload("res://scripts/save.gd")
const SLOT="res://../.tools/alpha-flow.bin"
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.start_foundation(220,"Standard",[],["012"])
	m.s.auto=false
	var p=Vector2i(-12,0)
	assert(not m.build(p,"vault"))
	m.advance(38)
	assert(not m.Transfers.order(m,"500","field"))
	m.ops.Services.damage(m,p,2)
	assert(Save.write(m.s,SLOT))
	m.restore(Save.restore(SLOT))
	m.enable_core()
	assert(m.locate("500")==m.NONE)
	m.advance(112)
	print(m.s.shipments)
	assert(m.locate("500")==p)
	assert(m.s.ledger.filter(func(l):return l[1]=="Доставка").size()==1)
	m.advance(20)
	assert(not m.s.orders)
	print("PASS A07 one shipment and invoice, expiry")
	var c=m.ops.Custody
	assert(not c.order(m,2) and not c.order(m,3))
	assert(c.order(m,1))
	m.advance(65)
	assert(m.counts.d==6 and not m.s.convoys)
	var killed=0
	for a in m.s.people:
		if a.role=="d" and killed<3:
			m.ops.Services.harm(m,a,500,"Травма")
			killed+=1
	m.advance(2)
	assert(m.s.ethics==3 and c.order(m,1))
	m.advance(135)
	assert(not m.s.ethics)
	print("PASS A10 quota, intake, sanctions, review")
	m.Ledger.post(m,-m.s.cash-9000,"Фикстура расходов")
	m.advance(6)
	assert(m.s.arrears>0)
	assert(not m.Ledger.ask(m,"Наука"))
	assert(m.Ledger.ask(m,"Наука"))
	m.advance(8)
	assert(m.s.cash<0 and m.s.cash>-7000)
	var cash=50000.0
	for row in m.s.ledger: cash+=row[2]
	print(cash," ",m.s.cash)
	assert(absf(cash-m.s.cash)<0.02)
	print("PASS A09 debt, relief, reconciliation")
	quit()
