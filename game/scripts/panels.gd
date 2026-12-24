extends "res://scripts/ui.gd"

const C = preload("res://data/config.gd")
const Save = preload("res://scripts/save.gd")
const TITLES = {"build":"Стройка","staff":"Персонал","scp":"Архив SCP","finance":"Финансы","control":"Управление","system":"Дирекция","start":"УЗЕЛ 07   /   Архив","new":"Новая партия","room":"Модуль","place":"Установка","remove":"Снос","end":"Связь потеряна","card":"Досье объекта","dev":"Отладка"}
var sim = preload("res://scripts/sim.gd").new()
var view = preload("res://scripts/view.gd").new()
var hud := Control.new()
var page = ""
var panel: PanelContainer
var list: VBoxContainer
var scroll: ScrollContainer
var chosen := Vector2i.ZERO
var mode := ""
var subject := ""
var toast: Label
var until := 0
var previous := ""

func money(value):
	return "$ %s" % String.num(value,0)

func message(text):
	toast.text = text
	until = Time.get_ticks_msec()+4300

func note(text, tint = Color("cad7e4"), font_size = 16):
	var l = label(list,text,tint,font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 280
	return l

func row():
	var line = HBoxContainer.new()
	list.add_child(line)
	return line

func action(text, call, tint = ICE):
	return button(list,text,call,tint)

func done(error, target, success = "Готово"):
	message(error if error else success)
	sim.account()
	view.queue_redraw()
	var offset = scroll.scroll_vertical if page == target and is_instance_valid(scroll) else 0
	if not error or page == target:
		open_menu(target)
		if offset:
			scroll.set_deferred("scroll_vertical",offset)

func close():
	open_menu("")

func open_menu(key):
	if page in ["start","end","new"] and key != page and key != "new":
		return
	page = key
	if is_instance_valid(panel):
		panel.get_parent().remove_child(panel)
		panel.queue_free()
	view.preview = null
	view.queue_redraw()
	if page == "":
		return
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",surface(INK))
	hud.add_child(panel)
	var area = safe_rect()
	var modal = key in ["start","end","new"]
	var width = 412 if modal else 360
	var height = area.size.y-140
	place(panel,Rect2(Vector2(area.get_center().x-width/2.0 if modal else area.end.x-width,area.position.y+69),Vector2(width,height)))
	var col = VBoxContainer.new()
	panel.add_child(col)
	var head = HBoxContainer.new()
	col.add_child(head)
	label(head,TITLES[page],ICE,20,true)
	if not modal:
		button(head,"×",close,RED,false)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	col.add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation",7)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(list)
	content(key)

func select_cell(cell):
	if page in ["start","end","new"]:
		return
	chosen = cell
	if page == "place":
		open_menu("place")
	elif cell in sim.s.rooms:
		open_menu("room")
	else:
		open_menu("build")

func start(fresh):
	var state = Save.restore() if not fresh else null
	if fresh:
		sim.reset()
	elif state != null:
		sim.restore(state)
	else:
		message("Нет исправного сохранения")
		return
	page = ""
	open_menu("end" if sim.s.end else "")
	view.focus_at(Vector2i.ZERO)
	Save.write(sim.s)

func ask_new():
	previous = page
	open_menu("new")

func cancel_new():
	page = ""
	open_menu(previous)

func prepare(kind):
	mode = kind
	if chosen in sim.s.rooms:
		for p in sim.cells:
			for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
				if not sim.check(p+d,kind):
					chosen = p+d
					open_menu("place")
					return
	open_menu("place")

func card(id):
	subject = id
	open_menu("card")

func content(key):
	var s = sim.s
	match key:
		"start","system":
			if key == "start":
				note("PROJECT CONTAINMENT   /   01",GOLD)
				action("Продолжить",start.bind(false))
			else:
				action("Сохранить",func(): call("save_game"))
				action("Загрузить",start.bind(false))
			action("Новая партия",ask_new,GOLD)
			note("Стройте камеры рядом со шлюзом. Выберите камеру и запросите объект. Для нового этажа соедините два лифта по вертикали.")
			note("Перетащите карту одним пальцем. Масштаб меняется двумя пальцами или колесом мыши.")
		"end":
			note(s.end,RED,22)
			note("Прожито дней    %d\nМаксимум    %s\nПолучено SCP    %d\nНарушений    %d\nПотери    %d\nОтражено штурмов    %d" % [sim.day()-1,money(s.stats.peak),s.stats.acquired,s.stats.breaches,s.stats.deaths,s.stats.defended],Color.WHITE,18)
			action("Новая партия",ask_new)
		"new":
			note("Текущая партия будет заменена.")
			action("Начать заново",start.bind(true),RED)
			action("Назад",cancel_new)
		"build":
			note("Камера граничит со шлюзом или камерой своего класса.")
			for kind in C.ROOMS:
				if kind != "entry":
					var r = C.ROOMS[kind]
					action("%s    %s" % [r[0],money(r[1])],prepare.bind(kind),GOLD if kind in C.CLASSES else ICE)
		"place":
			var r = C.ROOMS[mode]
			var error = sim.check(chosen,mode)
			view.preview = chosen
			view.valid = not error
			note("%s   •   %s" % [r[0],money(r[1])],GOLD,19)
			note(r[4]+"   /   $%d в день" % r[2])
			note(error if error else "Позиция %d, %d подходит" % [chosen.x,chosen.y],RED if error else ICE)
			action("Построить",func(): done(sim.build(chosen,mode),"","Модуль введён в строй"))
			action("Другой модуль",open_menu.bind("build"))
		"room":
			room_info()
		"remove":
			note("Снести модуль №%d? Возврат %s" % [s.rooms[chosen].id,money(C.ROOMS[s.rooms[chosen].kind][1]*C.REFUND)])
			action("Подтвердить снос",func(): done(sim.demolish(chosen),"","Модуль снят"),RED)
			action("Отмена",open_menu.bind("room"))
		"staff":
			for role in C.STAFF:
				staff_line(role)
			note("Подготовка охраны   /   "+money(C.TRAIN),GOLD)
			for i in 3:
				train_line(i)
		"scp":
			for id in C.OBJECTS:
				var p = sim.locate(id)
				action("SCP-%s    %s    %s" % [id,C.OBJECTS[id][0].to_upper(),"◆" if p != sim.NONE else money(C.OBJECTS[id][2])],card.bind(id))
		"card":
			var d = C.OBJECTS[subject]
			var p = sim.locate(subject)
			note("SCP-"+subject+"    /    "+d[0].to_upper(),GOLD,20)
			note(d[1],Color.WHITE,18)
			note(d[8])
			note("Фонд +$%d   •   камера −$%d / день" % [d[3],C.ROOMS[d[0]][2]])
			if p == sim.NONE:
				action("Получить   "+money(d[2]),func(): done(sim.acquire(subject),"scp"))
			else:
				note("Риск за проверку   %.1f%%" % (100*sim.Inc.risk(sim,subject)))
				action("К камере",func(): view.focus_at(p); close())
		"finance":
			var net = sim.income-sim.expense
			note("За сутки    /    %+d $" % net,GOLD,21)
			note("Доходы    +%s\nФонд и объекты    %s\nИсследования    %s" % [money(sim.income),money(sim.income-sim.research),money(sim.research)],ICE,18)
			note("Расходы    −%s\nЗарплаты    %s\nПомещения и SCP    %s" % [money(sim.expense),money(sim.wages),money(sim.expense-sim.wages)],RED,18)
			note("До нуля   %.1f дн." % maxf(0,-s.cash/net) if net < 0 else "Положительный баланс потока")
		"control":
			if not sim.controls:
				note("Для ручного реагирования постройте центр управления. Охрана действует автоматически.")
			else:
				action("Световая сирена   "+("ВКЛ" if s.siren else "ВЫКЛ"),command.bind("siren"))
				action("Тревога   "+("ВКЛ" if s.alert else "ВЫКЛ"),command.bind("alert"),RED)
				action("Вызвать МОГ  •  "+money(C.CALL),command.bind("call"))
				note("Эпсилон-11 «Девятихвостая лиса»\nПрибытие через 10 с, смена 65 с.")
				var zones = []
				for p in sim.chambers:
					var z = s.rooms[p].zone
					if not z in zones:
						zones.append(z)
						action("№%d   %s   /   %s" % [z,s.rooms[p].kind.to_upper(),"Открыть" if sim.blocked(p) else "Закрыть"],command.bind("lock",z),GOLD)
			for line in s.log:
				note(line)

func staff_line(role):
	var data = C.STAFF[role]
	note("%s   %d / %d    •    $%d в день" % [data[0],sim.counts[role],sim.slots[role],data[2]])
	var line = row()
	button(line,"−",func(): done(sim.staff(role,false),"staff"),RED,false)
	button(line,"Нанять   "+money(data[3]),func(): done(sim.staff(role),"staff"))

func room_info():
	var r = sim.s.rooms[chosen]
	var d = C.ROOMS[r.kind]
	view.preview = chosen
	view.valid = true
	note("%s   /   №%d    ур. %d" % [d[0],r.id,r.level],GOLD,19)
	note(d[4])
	note("Мест %d   •   $%d в день" % [sim.capacity(r),d[2]*(1+0.2*(r.level-1))])
	if r.broken:
		note("Повреждение • ожидает ремонта",RED)
	if r.zone:
		note("Зона %d   •   %s" % [r.zone,"закрыта" if sim.blocked(chosen) else "доступна"])
		if r.scp:
			action("SCP-"+r.scp,card.bind(r.scp))
		else:
			for id in C.OBJECTS:
				if C.OBJECTS[id][0] == r.kind and sim.locate(id) == sim.NONE:
					order_line(id)
	if r.kind == "entry":
		action("Меню партии",open_menu.bind("system"))
		return
	if r.level < 3:
		action("Улучшить   "+money(sim.cost(r)),func(): done(sim.upgrade(chosen),"room"))
	action("Снести",open_menu.bind("remove"),RED)

func order_line(id):
	action("SCP-%s    %s" % [id,money(C.OBJECTS[id][2])],func(): done(sim.acquire(id,chosen),"room"))

func train_line(i):
	action(["Вооружение","Защита","Скорость"][i]+"   %d/3" % sim.s.training[i],func(): done(sim.Response.train(sim,i),"staff"))

func command(key,zone=0):
	done(sim.Response.command(sim,key,zone),"control")

func go_to_event():
	close()
	if sim.s.events:
		view.focus_at(sim.s.events.values()[0].pos)
	elif sim.s.raiders:
		view.focus_at(sim.s.raiders[0].pos)
	else:
		open_menu("control")
