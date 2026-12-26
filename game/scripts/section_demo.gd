extends RefCounted

static func populate(m):
	m.start_site()
	m.unlimited=true
	for item in [[4,0,"lift"],[4,1,"lift"],[3,1,"clinic"],[2,1,"lab"],[1,1,"generator"],[0,1,"shop"],[-1,1,"stairs"],[-2,1,"hall"],[-3,1,"stairs"],[-4,1,"post"],[-5,1,"lift"],[-5,2,"lift"],[-4,2,"clinic"],[-3,2,"stairs"],[-2,2,"lab"],[-1,2,"stairs"],[0,2,"generator"],[1,2,"gate"],[2,2,"safe"],[3,2,"gate"],[4,2,"lift"]]:
		var error=m.install(Vector2i(item[0],item[1]),item[2])
		if error: push_error(error)
	for k in ["doctor","science","engineer","guard","guard","doctor","science"]:
		m.staff(k)
	var positions=[Vector2i(-4,1),Vector2i(0,1),Vector2i(-2,2),Vector2i(-4,2)]
	for i in 4:
		var person=m.s.people[i]
		person.home=positions[i]
		person.pos=positions[i]
		person.next=positions[i]
		person.goal=positions[i]
	m.unlimited=false
	m.s.rooms[Vector2i(1,1)].level=3
	m.Infra.power(m)
	m.ops.init(m)
	m.account()
	m.restored.emit()
