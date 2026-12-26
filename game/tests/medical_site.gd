extends SceneTree
func _initialize():
	var m=preload("res://scripts/sim.gd").new()
	m.start_foundation()
	m.unlimited=true
	for k in ["medical","clinic","ward","morgue","quarantine"]:
		assert(not m.install(Vector2i(m.cells.size()-11,0),k))
	m.account()
	assert(not m.Roster.hire(m,"doctor",0))
	m.advance(7)
	var patient=m.s.people[0]
	m.ops.Services.harm(m,patient,50,"Травма")
	assert(m.ops.Medicine.state(m,patient)=="Тяжёлое ранение")
	var seen=false
	for i in 820:
		m.tick()
		if m.s.rooms[patient.pos].kind=="ward": seen=true
		if patient.hp==m.ops.maximum(m,patient): break
	assert(seen and patient.hp==m.ops.maximum(m,patient))
	m.ops.Services.harm(m,patient,15,"Нарушение содержания")
	var isolated=false
	for i in 600:
		m.tick()
		if m.s.rooms[patient.pos].kind=="quarantine": isolated=true
		if patient.hp==m.ops.maximum(m,patient): break
	assert(isolated and patient.hp==m.ops.maximum(m,patient))
	m.ops.Services.harm(m,patient,500,"Травма")
	m.advance(1)
	assert(m.s.bodies.has(patient.id))
	var stored=false
	for i in 900:
		m.tick()
		if m.s.bodies.get(patient.id,{}).get("stored",false):
			stored=true
			break
	assert(stored)
	print("PASS triage, ward, quarantine and physical transfer to morgue")
	quit()
