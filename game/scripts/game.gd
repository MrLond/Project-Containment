extends "res://scripts/panels.gd"

var clock_label: Label
var money_label: Label
var flow: Label
var speeds := []
var autosave := 0.0
var elapsed := 0.0
var frozen := false
var incident: Button

func _ready():
	TranslationServer.set_locale("ru")
	sim.notice.connect(message)
	view.sim = sim
	add_child(view)
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.tapped.connect(select_cell)
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hud)
	hud.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(layout)
	layout()
	if not testing and Save.restore() != null:
		open_menu("start")
	else:
		message("Стройка   /   Выберите класс и поставьте камеру у шлюза")

func layout():
	if not is_node_ready():
		return
	for node in hud.get_children():
		hud.remove_child(node)
		node.queue_free()
	var area = safe_rect()
	var top = bar(hud, Rect2(area.position,Vector2(area.size.x,60)))
	button(top,"УЗЕЛ  07",open_menu.bind("system"),ICE,false)
	clock_label = label(top,"",Color.WHITE,17,true)
	money_label = label(top,"",GOLD,20,true)
	flow = label(top,"",ICE,16,true)
	speeds.clear()
	for i in 4:
		speeds.append(button(top,["Ⅱ","×1","×2","×3"][i],set_speed.bind(i),ICE,false))
	var bottom = bar(hud,Rect2(area.position+Vector2(0,area.size.y-62),Vector2(area.size.x,62)))
	for key in ["build","staff","scp","finance","control"]:
		var nav = button(bottom,"NAV_"+key.to_upper(),open_menu.bind(key),Color("dcebf5"))
		nav.icon = view.art.glyph(key)
		nav.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		nav.add_theme_font_size_override("font_size",16)
	incident = button(hud,"",go_to_event,RED,false)
	incident.position = Vector2(area.position.x,area.end.y-122)
	incident.visible = false
	toast = label(hud,"",GOLD,16)
	var background = surface(Color("0b1c2bea"))
	background.content_margin_top = 3
	background.content_margin_bottom = 3
	toast.add_theme_stylebox_override("normal",background)
	toast.position = area.position+Vector2(0,68)
	toast.mouse_filter = MOUSE_FILTER_IGNORE
	toast.visible = false
	view.clamp_camera()
	open_menu(page)
	refresh()

func set_speed(rate):
	if page not in ["start","end","new"]:
		sim.s.speed = rate
	refresh()

func refresh():
	var s = sim.s
	incident.visible = not (s.events.is_empty() and s.raiders.is_empty() and not s.eta and not s.stay and not s.siren and not s.alert)
	var status = "ТРЕВОГА" if s.alert else "СИРЕНА" if s.siren else ""
	if s.raiders:
		var eta = s.raiders[0].get("approach",0.0)
		status = "КПП   /   До штурма %d с" % ceili(eta) if eta>0 else "ШТУРМ"
	if s.events:
		var e = s.events.values()[0]
		status = "ЧС    /   Зона %d   •   SCP-%s" % [s.rooms[e.home].zone,e.id]
	if s.events and s.raiders:
		status += " + КПП %d с" % ceili(s.raiders[0].approach) if s.raiders[0].get("approach",0)>0 else " + ШТУРМ"
	if s.events.size()>1:
		status += "  ×%d" % s.events.size()
	if s.eta > 0 or s.stay>0:
		status += "   МОГ   %d с" % ceili(maxf(s.eta,s.stay))
	if s.debt > 0 or s.loss>1:
		incident.visible = true
		status += "   " + ("Долг   %d с" % ceili(120-s.debt) if s.debt>0 else "Риск %d%%" % int(s.loss/1.2))
	incident.text = status
	incident.reset_size()
	clock_label.text = "  День %02d   %02d:%02d" % [sim.day(),int(sim.s.time*24/60)%24,int(sim.s.time*24)%60]
	money_label.text = money(sim.s.cash)
	var net = sim.income-sim.expense
	flow.text = "%+d $ / день" % net
	flow.modulate = ICE if net >= 0 else RED
	for i in 4:
		speeds[i].modulate = Color.WHITE if i == sim.s.speed else Color("8291a3")

func _process(delta):
	if frozen or not is_instance_valid(clock_label):
		return
	if page not in ["start","end","new"]:
		sim.advance(minf(delta,0.5))
		if sim.s.end:
			open_menu("end")
			save_game(false)
		if sim.s.speed and (sim.s.people or sim.s.events or sim.s.raiders or sim.s.siren or sim.s.alert):
			view.queue_redraw()
		autosave += delta
		if autosave > 30:
			save_game(false)
	elapsed += delta
	if elapsed > 0.15:
		elapsed = 0
		refresh()
		if page == "finance":
			update_finances()
		if page == "dev" and is_instance_valid(metrics):
			metrics.text = "%d FPS   /   %d модулей   /   %d агентов" % [Engine.get_frames_per_second(),sim.cells.size(),sim.s.people.size()+sim.s.raiders.size()]
		if Time.get_ticks_msec() > until:
			toast.text = ""
		toast.visible = not toast.text.is_empty()

func save_game(show = true):
	autosave = 0
	if testing or page == "start" or not is_node_ready():
		return
	if not Save.write(sim.s):
		message("Ошибка записи")
	elif show:
		message("Сохранено")

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST]:
		frozen = true
		if is_node_ready() and (page != "new" or previous != "start"):
			save_game(false)
		view.touches.clear()
	elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:
		frozen = false
