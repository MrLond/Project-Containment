extends "res://scripts/ui.gd"

var sim = preload("res://scripts/sim.gd").new()
var view = preload("res://scripts/view.gd").new()
var hud := Control.new()
var clock_label: Label
var money_label: Label
var speeds := []

func _ready():
	TranslationServer.set_locale("ru")
	view.sim = sim
	add_child(view)
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.tapped.connect(select)
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hud)
	hud.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(layout)
	layout()

func layout():
	if not is_node_ready():
		return
	for node in hud.get_children():
		hud.remove_child(node)
		node.queue_free()
	var area = safe_rect()
	var top = bar(hud, Rect2(area.position,Vector2(area.size.x,60)))
	label(top,"  ◈  УЗЕЛ  07   ",ICE,19)
	clock_label = label(top,"",Color.WHITE,17,true)
	money_label = label(top,"",GOLD,21,true)
	speeds.clear()
	for i in 4:
		speeds.append(button(top,["Ⅱ","×1","×2","×3"][i],set_speed.bind(i),ICE,false))
	view.clamp_camera()
	refresh()

func set_speed(rate):
	sim.s.speed = rate
	refresh()

func refresh():
	clock_label.text = "День %02d   %02d:%02d" % [sim.day(),int(sim.s.time*24/60)%24,int(sim.s.time*24)%60]
	money_label.text = "$ %d" % sim.s.cash
	for i in 4:
		speeds[i].modulate = Color.WHITE if i == sim.s.speed else Color("8898ad")

func select(cell):
	view.preview = cell
	view.valid = not sim.s.rooms.has(cell)
	view.queue_redraw()

func _process(delta):
	sim.advance(minf(delta,0.5))
	refresh()
