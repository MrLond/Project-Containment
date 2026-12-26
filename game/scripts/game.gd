extends "res://scripts/panels.gd"

var power_label: Label
var site_label: Label
var trust_label: Label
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
	if not touch_ui() and get_window().size.x>=1200:
		get_window().content_scale_size=Vector2i(1280,720)
	if not testing:
		var cfg=ConfigFile.new()
		if cfg.load("user://visual.cfg")==OK:
			view.quality=clampi(cfg.get_value("visual","quality",2),0,2)
			view.dim=cfg.get_value("visual","dim",false)
	sim.notice.connect(message)
	var demo="--section" in OS.get_cmdline_user_args()
	if demo:
		testing=true
		preload("res://scripts/section_demo.gd").populate(sim)
	elif not testing:
		sim.start_foundation()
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
	if demo:
		view.zoom=2.6
		view.center=Vector2(-100,59)
		view.clamp_camera()
		toggle_section()
	elif not testing:
		frame_site()
	if not testing:
		open_menu("start")
	else:
		message("Выберите сотрудника, чтобы следовать за ним" if touch_ui() else "F6   Разрез 2.5D     •     R   Исследования     •     F2   Обзор     •     F4   Слои     •     H   Скрыть панели")

func layout():
	if not is_node_ready():
		return
	for node in hud.get_children():
		hud.remove_child(node)
		node.queue_free()
	var area = safe_rect()
	var h=54 if touch_ui() else 38
	var top = bar(hud, Rect2(area.position,Vector2(area.size.x,h)))
	var badge=button(top,"УЗЕЛ 07",open_menu.bind("system"),ICE,false)
	badge.icon=preload("res://assets/seal.svg")
	badge.add_theme_constant_override("h_separation",9)
	badge.add_theme_stylebox_override("normal",surface(INK,INK))
	clock_label = label(top,"",Color.WHITE,17,true)
	money_label = label(top,"",GOLD,20,true)
	flow = label(top,"",ICE,16,true)
	power_label=label(top,"",ICE,15,true)
	power_label.tooltip_text="Потребление / доступная мощность"
	trust_label=label(top,"",ICE,15,true)
	trust_label.tooltip_text="Доверие руководства Фонда"
	site_label=label(top,"",ICE,14,true)
	site_label.tooltip_text="Известность • сотрудники / койки"
	var emergency=button(top,"!",func():
		if page not in ["start","new","end"]: command("alert"),RED,false)
	emergency.tooltip_text="Общая тревога / отбой"
	var options_button=button(top,"",open_menu.bind("options"),ICE,false)
	options_button.icon=view.art.glyph("layers")
	options_button.tooltip_text="Слои (L) · Вспышки · Графика · Скрыть (H)"
	speeds.clear()
	for i in 4:
		var speed=button(top,["Ⅱ","×1","×2","×3"][i],set_speed.bind(i),ICE,false)
		speed.toggle_mode=true
		speed.add_theme_stylebox_override("normal",surface(INK,INK))
		speed.add_theme_stylebox_override("pressed",surface(Color("dbc18f"),Color("dbc18f")))
		speed.add_theme_color_override("font_pressed_color",INK)
		speeds.append(speed)
	var bottom = bar(hud,Rect2(area.position+Vector2(0,area.size.y-h),Vector2(area.size.x,h)))
	for key in ["build","staff","scp","research","finance","control"]:
		var nav = button(bottom,"Наука" if key=="research" and touch_ui() else "Исследования" if key=="research" else "NAV_"+key.to_upper(),open_menu.bind(key),ICE)
		if sim.s.get("alpha",false) and key=="finance":
			nav.text="Директор"
			nav.pressed.disconnect(nav.pressed.get_connections()[0].callable)
			nav.pressed.connect(open_menu.bind("director"))
		if key=="control": nav.text="Безопасность"
		nav.icon = view.art.glyph(key)
		nav.tooltip_text=TITLES[key]+"   /   "+{"build":"B","staff":"P","scp":"Архив","research":"R","finance":"F","control":"C"}[key]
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
		nav.add_theme_font_size_override("font_size",15)
	incident = button(hud,"",go_to_event,RED,false)
	incident.position = Vector2(area.position.x,area.end.y-h*2-4)
	incident.add_theme_stylebox_override("normal",surface(Color("582b25"),Color("bb5c49")))
	incident.add_theme_color_override("font_color",Color("ffead5"))
	incident.visible = false
	toast = label(hud,"",GOLD,16)
	var background = surface(Color("1c1e1cf5"))
	background.content_margin_top = 3
	background.content_margin_bottom = 3
	toast.add_theme_stylebox_override("normal",background)
	toast.position = area.position+Vector2(0,h+5)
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
	if s.get("alpha",false) and not status and s.requests and not s.study:
		incident.visible=true
		status="RSC   /   Запрос в терминале"
	incident.text = status
	incident.tooltip_text=status
	incident.clip_text=true
	incident.custom_minimum_size.x=minf(safe_rect().size.x*0.65,32+ThemeDB.fallback_font.get_string_size(status,0,-1,16).x)
	incident.reset_size()
	var grid=s.get("grid",{})
	var available=grid.get("main",0)+(grid.get("reserve",0) if grid.get("backup",false) else 0)
	power_label.text="ϟ %d/%d кВт"%[grid.get("load",0),available]
	power_label.modulate=RED if grid.get("used",0)<grid.get("load",0) else ICE
	site_label.visible=s.get("v2",false) and not touch_ui() and size.x>=1200
	if site_label.visible: site_label.text="SCP %d  •  %d/%d"%[sim.chambers.filter(func(p):return not s.rooms[p].scp.is_empty()).size(),s.residents,s.beds]
	trust_label.text="◆ %d / 100"%s.get("trust",0)
	trust_label.modulate=RED if s.get("trust",70)<30 else Color("94d7bf")
	clock_label.text = (" Д%02d  ·  %02d:%02d" if touch_ui() else "   ДЕНЬ %02d    /    %02d:%02d") % [sim.day(),int(sim.s.time*24/60)%24,int(sim.s.time*24)%60]
	money_label.text = "∞ $" if sim.unlimited else money(sim.s.cash)
	var net = sim.income-sim.expense
	flow.text = ("%+d$/д" if touch_ui() else "%+d $ / день") % net
	flow.modulate = Color("b0c9a8") if net >= 0 else RED
	for i in 4:
		speeds[i].set_pressed_no_signal(i==sim.s.speed)

func _process(delta):
	if frozen or not is_instance_valid(clock_label):
		return
	if page not in ["start","end","new"]:
		var axis=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
		if axis:
			view.follow=0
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
		if page=="person": update_identity()
		if page=="card" and is_instance_valid(intel): intel.text=archive_status()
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
		if is_node_ready() and (page != "new" and page!="start"):
			save_game(false)
		view.touches.clear()
	elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:
		frozen = false

func _input(event):
	if not hud.visible and event is InputEventScreenTouch and event.pressed and event.index==2:
		hide_ui()
		return
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo or page in ["start","new","end"]:
		return
	if not hud.visible and event.keycode in [KEY_ESCAPE,KEY_H]:
		hide_ui()
		return
	if not hud.visible and event.keycode not in [KEY_1,KEY_2,KEY_3,KEY_SPACE,KEY_F2,KEY_HOME]:
		hide_ui()
	match event.keycode:
		KEY_H: hide_ui()
		KEY_F2: overview()
		KEY_L: set_layer((view.layer+1)%view.LAYERS.size())
		KEY_F4: open_menu("options")
		KEY_ESCAPE: close()
		KEY_SPACE: set_speed(0 if sim.s.speed else 1)
		KEY_1,KEY_2,KEY_3: set_speed(event.keycode-KEY_1+1)
		KEY_B: open_menu("build")
		KEY_P: open_menu("staff")
		KEY_R: open_menu("research")
		KEY_F: open_menu("finance")
		KEY_C: open_menu("control")
		KEY_T:
			if sim.s.get("alpha",false): open_menu("director")
		KEY_F5: save_game()
		KEY_F6: toggle_section()
		KEY_HOME: view.focus_at(Vector2i.ZERO)
		KEY_F3: open_menu("dev")
		_: return
	get_viewport().set_input_as_handled()
