extends "res://scripts/panels.gd"

var clock_label: Label
var money_label: Label
var flow: Label
var speeds := []
var autosave := 0.0
var elapsed := 0.0
var frozen := false
var incident: Button
var tick_us=0

func _ready():
	TranslationServer.set_locale("ru")
	sim.notice.connect(message)
	if not testing:
		sim.start_site()
	view.sim = sim
	add_child(view)
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.tapped.connect(select_cell)
	view.inspected.connect(inspect_person)
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hud)
	hud.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(layout)
	layout()
	if not testing:
		frame_site()
	if not testing and Save.continue_game() != null:
		open_menu("start")
	else:
		message("R — исследование SCP-500   •   B — стройка   •   F — питание и бюджет")

func layout():
	if not is_node_ready():
		return
	for node in hud.get_children():
		hud.remove_child(node)
		node.queue_free()
	var area = safe_rect()
	var top = bar(hud, Rect2(area.position,Vector2(area.size.x,54)))
	var badge=button(top,"УЗЕЛ 07",open_menu.bind("system"),ICE,false)
	badge.icon=preload("res://assets/seal.svg")
	badge.add_theme_constant_override("h_separation",9)
	badge.add_theme_stylebox_override("normal",surface(INK,INK))
	clock_label = label(top,"",Color.WHITE,17,true)
	money_label = label(top,"",GOLD,20,true)
	flow = label(top,"",ICE,16,true)
	speeds.clear()
	for i in 4:
		var speed=button(top,["Ⅱ","×1","×2","×3"][i],set_speed.bind(i),ICE,false)
		speed.toggle_mode=true
		speed.add_theme_stylebox_override("normal",surface(INK,INK))
		speed.add_theme_stylebox_override("pressed",surface(Color("dbc18f"),Color("dbc18f")))
		speed.add_theme_color_override("font_pressed_color",INK)
		speeds.append(speed)
	var bottom = bar(hud,Rect2(area.position+Vector2(0,area.size.y-54),Vector2(area.size.x,54)))
	for key in ["build","staff","scp","finance","control"]:
		var nav = button(bottom,"NAV_"+key.to_upper(),open_menu.bind(key),ICE)
		nav.icon = view.art.glyph(key)
		nav.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		nav.toggle_mode = true
		nav.add_theme_stylebox_override("normal",surface(INK,INK))
		nav.add_theme_stylebox_override("pressed",surface(Color("484638"),GOLD))
		nav.add_theme_constant_override("h_separation",8)
		tabs[key]=nav
		if key!="control":
			var sep=VSeparator.new()
			var rule=StyleBoxLine.new()
			rule.vertical=true
			rule.color=Color("4e514b")
			sep.add_theme_stylebox_override("separator",rule)
			sep.custom_minimum_size.x=1
			bottom.add_child(sep)
		nav.add_theme_font_size_override("font_size",16)
	incident = button(hud,"",go_to_event,RED,false)
	incident.position = Vector2(area.position.x,area.end.y-112)
	incident.add_theme_stylebox_override("normal",surface(Color("582b25"),Color("bb5c49")))
	incident.add_theme_color_override("font_color",Color("ffead5"))
	incident.visible = false
	toast = label(hud,"",GOLD,16)
	var background = surface(Color("1c1e1cf5"))
	background.content_margin_top = 3
	background.content_margin_bottom = 3
	toast.add_theme_stylebox_override("normal",background)
	toast.position = area.position+Vector2(0,60)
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
	if page=="control":
		refresh_alarms()
	var status = "СИРЕНА" if s.siren else ""
	if s.raiders:
		var eta = s.raiders[0].get("approach",0.0)
		status = "КПП   /   До штурма %d с" % ceili(eta) if eta>0 else "ШТУРМ"
	if s.events:
		var e = s.events.values()[0]
		status = "ЧС    /   №%d   •   SCP-%s" % [s.rooms[e.home].id,e.id]
		if s.get("core",false):
			status+=" • "+e.get("cause","")
	if s.events and s.raiders:
		status += " + КПП %d с" % ceili(s.raiders[0].approach) if s.raiders[0].get("approach",0)>0 else " + ШТУРМ"
	if s.events.size()>1:
		status += "  ×%d" % s.events.size()
	if s.eta > 0 or s.stay>0:
		status += "   МОГ   %d с" % ceili(maxf(s.eta,s.stay))
	if s.get("recovery",0)>0:
		incident.visible=true
		status+="  Восстановление %d с"%ceili(s.recovery-s.time)
	if s.debt > 0 or s.loss>1:
		incident.visible = true
		status += "   " + ("Долг   %d с" % ceili(120-s.debt) if s.debt>0 else "Риск %d%%" % int(s.loss/1.2))
	if s.get("hot",{}) and not s.alert:
		status="ЛОКАЛЬНАЯ   /   "+status
	if s.alert:
		status=sim.ops.O.ALARMS[s.alarm_mode].to_upper()+("   /   "+status if status else "")
	incident.text = status
	incident.reset_size()
	clock_label.text = "   ДЕНЬ %02d    /    %02d:%02d" % [sim.day(),int(sim.s.time*24/60)%24,int(sim.s.time*24)%60]
	money_label.text = "∞ $" if sim.unlimited else money(sim.s.cash)
	var net = sim.income-sim.expense
	flow.text = "%+d $ / день" % net
	flow.modulate = Color("b0c9a8") if net >= 0 else RED
	for i in 4:
		speeds[i].set_pressed_no_signal(i==sim.s.speed)

func _process(delta):
	if frozen or not is_instance_valid(clock_label):
		return
	if page not in ["start","end","new"]:
		var axis=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
		if axis:
			view.center+=axis.normalized()*delta*480/view.zoom
			view.clamp_camera(false)
	view.camera_frame(delta)
	if page not in ["start","end","new"]:
		var begin=Time.get_ticks_usec()
		var before=sim.s.time
		sim.advance(minf(delta,0.5))
		if sim.s.time>before:
			tick_us=roundi((Time.get_ticks_usec()-begin)*sim.STEP/(sim.s.time-before))
		view.motion.sample(sim)
		if sim.s.end:
			open_menu("end")
			save_game(false)
		if sim.s.speed and (view.shutters or sim.s.people or sim.s.events or sim.s.raiders or sim.s.siren or sim.s.alert):
			view.queue_redraw()
		autosave += delta
		if autosave > 30:
			save_game(false)
	elapsed += delta
	if elapsed > 0.15:
		elapsed = 0
		refresh()
		if is_instance_valid(live) and live.is_inside_tree():
			live.text=live_text()
		if page == "finance":
			update_finances()
		if page == "dev" and is_instance_valid(metrics):
			metrics.text = "%d FPS   /   %d модулей   /   %d агентов\nТакт со снимком движения %d мкс" % [Engine.get_frames_per_second(),sim.cells.size(),sim.s.people.size(),tick_us]
		if Time.get_ticks_msec() > until:
			toast.text = ""
		toast.visible = not toast.text.is_empty()

func save_game(show = true):
	autosave = 0
	if testing or page == "start" or not is_node_ready():
		return
	if not Save.write(sim.s,Save.CORE_SLOT):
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

func _input(event):
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo or page in ["start","new","end"]:
		return
	match event.keycode:
		KEY_ESCAPE: close()
		KEY_SPACE: set_speed(0 if sim.s.speed else 1)
		KEY_1,KEY_2,KEY_3: set_speed(event.keycode-KEY_1+1)
		KEY_B: open_menu("build")
		KEY_P: open_menu("staff")
		KEY_R: open_menu("research")
		KEY_F: open_menu("finance")
		KEY_C: open_menu("control")
		KEY_F5: save_game()
		KEY_HOME: view.focus_at(Vector2i.ZERO)
		KEY_F3: open_menu("dev")
		_: return
	get_viewport().set_input_as_handled()
