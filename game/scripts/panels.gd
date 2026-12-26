extends "res://scripts/ui.gd"

const C = preload("res://data/config.gd")
const Files = preload("res://data/records.gd")
var tabs := {}
const Save = preload("res://scripts/save.gd")
const Inspect=preload("res://scripts/inspection.gd")
var live: Label
var person_id=0
var difficulty="Standard"
var custom_rules=[2200,70,100,100,100]
var world_number=1234
var hiring=""
var moving_plan=null
var floors=1
var span=1
const Terminal=preload("res://scripts/terminal.gd")
const TITLES = {"director":"Терминал директора","duty":"Личный состав","surface":"Поверхность","market":"Внешние предложения","options":"Отображение","orders":"Распоряжения","hire":"Кандидаты","person":"Сотрудник","research":"Исследования","journal":"Сводка","dept":"Сектор","build":"Стройка","modules":"Модули","staff":"Персонал","scp":"Архив SCP","finance":"Финансы","control":"Управление","system":"Дирекция","start":"УЗЕЛ 07   /   Архив","new":"Новая партия","room":"Модуль","place":"Установка","remove":"Снос","end":"Связь потеряна","card":"Досье объекта","dev":"Отладка","credits":"Источники"}
var sim = preload("res://scripts/sim.gd").new()
var view = preload("res://scripts/view.gd").new()
var hud := Control.new()
var page = ""
var panel: PanelContainer
var list: VBoxContainer
var scroll: ScrollContainer
var chosen := Vector2i.ZERO
var mode := ""
var section := "admin"
var subject := ""
var toast: Label
var until := 0
var testing := false
var previous := ""
var selected_event := 0
var metrics: Label
var footer: VBoxContainer
var finance_text: Label
var cutoff_text: Label

func money(value):
	return "$ %s" % String.num(value,0)

func message(text):
	toast.text = text
	toast.reset_size()
	toast.visible = true
	until = Time.get_ticks_msec()+4300

func note(text, tint = Color("d3d4ca"), font_size = 16):
	var l = label(list,text,tint,font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 200
	return l

func row():
	var line = HBoxContainer.new()
	list.add_child(line)
	return line

func action(text, call, tint = ICE):
	return button(list,text,call,tint)

func done(error, target, success = "Готово"):
	sim.account()
	view.queue_redraw()
	var offset = scroll.scroll_vertical if page == target and is_instance_valid(scroll) else 0
	if not error or page == target:
		open_menu(target)
		if offset:
			scroll.set_deferred("scroll_vertical",offset)
	message(error if error else success)

func close():
	open_menu("")

func open_menu(key):
	if page in ["start","end","new"] and key != page and key != "new":
		if key in tabs:
			tabs[key].set_pressed_no_signal(false)
		return
	if key == "dev" and not OS.is_debug_build():
		return
	gauges.clear()
	if key in ["end","start","new"]:
		hud.show()
		view.no_hud=false
	view.selected=chosen if key=="room" else null
	page = key
	var selected = {"modules":"build","place":"build","card":"scp"}.get(key,key)
	for tab in tabs:
		tabs[tab].set_pressed_no_signal(tab==selected)
	if key != "":
		toast.text = ""
		toast.visible = false
	if is_instance_valid(panel) and panel.get_parent():
		panel.get_parent().remove_child(panel)
		panel.queue_free()
	panel = null
	if key in ["place","modules","build"] and view.cutaway:
		view.cutaway.queue_free()
		view.cutaway=null
	view.building = page in ["build","modules","place"]
	view.ghost = mode if page == "place" else ""
	view.preview_span=1
	view.preview = null
	view.queue_redraw()
	if page == "":
		return
	panel = PanelContainer.new()
	var paper=key=="card"
	panel.add_theme_stylebox_override("panel",surface(Color("e0d9c3"),Color("aca68f")) if paper else surface(INK))
	hud.add_child(panel)
	var area = safe_rect()
	var modal = key in ["start","end","new"]
	var width = 436 if modal or paper else 374
	if not touch_ui() and key in ["person","room","options","finance","journal","dept","system"]:
		width=maxf(272,roundf(area.size.x*0.265))
	var height = area.size.y-(120 if touch_ui() else 104)
	place(panel,Rect2(Vector2(area.get_center().x-width/2.0 if modal else area.end.x-width,area.position.y+(60 if touch_ui() else 44)),Vector2(width,height)))
	var col = VBoxContainer.new()
	panel.add_child(col)
	var head = HBoxContainer.new()
	col.add_child(head)
	label(head,"ФОНД SCP     /     ДОПУСК  3" if paper else TITLES[page].to_upper(),INK if paper else GOLD,16 if paper else 18,true)
	if not modal:
		button(head,"‹" if paper else "×",open_menu.bind("scp") if paper else close,ICE,false)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	col.add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation",5)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(list)
	footer=col
	content(key)

func select_cell(cell):
	if page in ["start","end","new"]:
		return
	if cell.y<sim.top_floor:
		if sim.s.raiders and sim.s.raiders[0].get("approach",0)>0 and page != "place":
			close()
			view.follow=0
			view.focus_approach()
		else:
			if sim.s.get("v2",false): open_menu("surface")
			else: message("Поверхность   •   Дорога к КПП")
		return
	if page!="place": cell=sim.upper.get(cell,cell)
	chosen = cell
	if page == "place":
		open_menu("place")
	elif cell in sim.s.rooms:
		open_menu("room")
	else:
		open_menu("build")

func frame_site():
	view.follow=0
	view.zoom=clampf(view.size.x/(6.7*view.TILE.x),1.85,3.0)
	view.center=Vector2(0,10 if sim.s.get("v2",false) else -26)
	view.clamp_camera()

func start(fresh):
	var state = Save.continue_game() if not fresh else null
	if fresh:
		if testing and not sim.s.get("v2",false): sim.start_site()
		elif testing and not sim.s.get("alpha",false): sim.start_preview()
		else: sim.start_foundation(world_number,difficulty,custom_rules)
	elif state != null:
		sim.restore(state)
		sim.enable_core()
	else:
		message("Нет исправного сохранения")
		return
	page = ""
	open_menu("end" if sim.s.end else "")
	frame_site()
	if not testing and not Save.write(sim.s,Save.CORE_SLOT):
		message("Ошибка записи")

func ask_new():
	previous = page
	open_menu("new")

func cancel_new():
	page = ""
	open_menu(previous)

func show_section(group):
	section = group
	open_menu("modules")

func open_design(id):
	var spec=sim.Site.DESIGN[id]
	prepare(spec[1])
	span=spec[2]
	floors=spec[3]
	open_menu("place")

func move_draft(pos):
	var draft=sim.s.plans[pos]
	moving_plan=pos
	chosen=pos
	span=draft.width
	floors=draft.height
	mode=draft.kind
	open_menu("place")

func prepare(kind):
	moving_plan=null
	floors=1
	span=1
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

func inspect_person(id):
	person_id=id
	open_menu("person")

func live_text():
	match page:
		"person":
			var info=Inspect.agent(sim,person_id)
			var a=sim.ops.people.get(person_id)
			if not a or a.hp<=0: return "Сотрудник выбыл"
			var summary=sim.ops.Medicine.state(sim,a)+"   /   "+(info.get_slice("\n\n",1) if "\n\n" in info else info)
			for id in a.get("expertise",{}):
				summary+="\nSCP-%s  •  опытов %d"%[id,a.expertise[id]]
			return summary
		"room":
			var occupants=[]
			var jobs=[]
			for a in sim.s.people:
				if a.pos!=chosen or a.hp<=0 or a.has("ride") or a.get("approach",0)>0: continue
				occupants.append("№"+str(a.id))
				var job=sim.s.tasks.get(a.id,{}).get("label","")
				if job and job not in jobs: jobs.append(job)
			return Inspect.room(sim,chosen)+"\nВнутри  "+(", ".join(occupants) if occupants else "—")+"\n"+" · ".join(jobs)
		"research": return Inspect.study(sim)
		"journal": return Inspect.journal(sim)
	return ""

func set_dept(key):
	sim.s.rooms[chosen].dept=key
	sim.ops.dirty=true
	open_menu("room")

func toggle_field(key):
	var r=sim.s.rooms[chosen]
	r[key]=not r.get(key,false)
	sim.routes.clear()
	sim.ops.dirty=true
	open_menu("room")

var alarm_buttons={}

func refresh_alarms():
	var s=sim.s
	for code in alarm_buttons:
		var b=alarm_buttons[code]
		var active=s.alarm_mode==code
		b.text=("Отбой • " if active else "")+sim.ops.O.ALARMS[code]
		b.disabled=not active and ((code=="breach" and not s.events) or (code=="raid" and not s.raiders))

func content(key):
	alarm_buttons.clear()
	var s = sim.s
	if s.get("alpha",false) and key in ["research","orders","director"]:
		Terminal.draw(self,key)
		return
	match key:
		"options": options()
		"person": identity()
		"journal":
			live=note(live_text())
		"dept":
			for k in sim.ops.O.DEPTS:
				action(sim.ops.O.DEPTS[k],set_dept.bind(k))
		"research":
			live=note(live_text(),GOLD)
			action("Автовыбор   "+("ВКЛ" if s.auto else "ВЫКЛ"),func(): s.auto=not s.auto; s.priority=""; open_menu("research"))
			if s.has("science"):
				note("Наука %d • второй этап требует испытательного зала"%s.science,GOLD)
			for id in C.OBJECTS:
				if sim.locate(id)!=sim.NONE and s.get("knowledge",{}).get(id,0)<2 and id in sim.ops.O.PROTOCOLS and id!=s.study.get("id",""):
					note(Inspect.protocol(sim,id)+("\nУглублённый опыт • нужен испытательный зал" if s.get("knowledge",{}).get(id,0) else ""))
					action("Назначить SCP-"+id,func(): done(sim.ops.Research.request(sim,id),"research"))
			for report in s.reports:
				note(report)
		"start","system":
			if key == "start":
				note("ALPHA   /   УЗЕЛ 07",GOLD)
				if Save.continue_game()!=null: action("Продолжить",start.bind(false))
				elif FileAccess.file_exists(Save.CORE_SLOT): note("Сохранение повреждено или несовместимо",RED)
			else:
				action("Сохранить",func(): call("save_game"))
				action("Загрузить",start.bind(false))
			action("Новая партия",ask_new,GOLD)
			if key=="system": action("Отображение и слои",open_menu.bind("options"))
			if key == "system" and OS.is_debug_build():
				action("Режим разработчика",open_menu.bind("dev"))
			note("SCP Foundation   •   CC BY-SA 3.0\nscpwiki.com   /   авторы и лицензия")
			if key == "system":
				action("Авторы",open_menu.bind("credits"))
			note("Стройте камеры рядом со шлюзом. Выберите камеру и запросите объект. Для нового этажа соедините два лифта по вертикали.")
			note("WASD / мышь — камера, колесо — масштаб. Пробел — пауза, 1–3 — скорость. B / P / R / F / C — стройка, персонал, исследования, финансы, управление. F5 — сохранить. F6 — экспериментальный разрез. Стройка открывается в 2D.")
		"credits":
			var f = FileAccess.open("res://ATTRIBUTION.md",FileAccess.READ)
			if f:
				note(f.get_as_text())
		"dev":
			metrics = note("Телеметрия",GOLD)
			action("Безлимит   /   "+("ВКЛ" if sim.unlimited else "ВЫКЛ"),func(): sim.unlimited=not sim.unlimited; open_menu("dev"))
			action("+ $50 000",dev_money)
			if s.get("core",false):
				for role in C.STAFF:
					if role!="mtf":
						action("+ "+C.STAFF[role][0],func(): done(sim.Roster.hire(sim,role,0),"dev"))
				for id in C.OBJECTS:
					if sim.locate(id)==sim.NONE:
						action("Тестовый SCP-"+id,func(): done(sim.acquire(id),"dev"))
				for p in sim.cells:
					var r=s.rooms[p]
					if r.scp:
						note("SCP-"+r.scp+" • "+(r.get("fault","") if r.get("fault","") else "Штатно"))
					action("Повредить №%d • "%r.id+C.ROOMS[r.kind][0],func(): sim.ops.Services.damage(sim,p,2); open_menu("dev"))
				for a in s.people:
					action("Задача №%d"%a.id,inspect_person.bind(a.id))
			if not s.get("core",false):
				action("Создать охранника",dev_staff)
			action("Маршруты   /   "+("ВКЛ" if view.debug_routes else "ВЫКЛ"),dev_routes)
			action("Штурм",dev_raid,RED)
			for id in C.OBJECTS:
				if sim.locate(id) != sim.NONE:
					action("ЧС    /   SCP-"+id,dev_breach.bind(id),RED)
		"end":
			note(s.end,RED,22)
			note("Прожито дней    %d\nМаксимум    %s\nПолучено SCP    %d\nНарушений    %d\nПотери    %d\nОтражено штурмов    %d" % [sim.day()-1,money(s.stats.peak),s.stats.acquired,s.stats.breaches,s.stats.deaths,s.stats.defended],Color.WHITE,18)
			action("Новая партия",ask_new)
		"new":
			note("Новая партия заменит активный слот альфы.")
			for k in sim.Rules.MODES:
				action(("✓  " if k==difficulty else "")+k,func(): difficulty=k; open_menu("new"))
			var values=custom_rules if difficulty=="Custom" else sim.Rules.MODES[difficulty]
			for i in 5:
				var desc=["Финансирование $/д","Доверие O5","Внешний риск %","Стройка %","Помощь %"][i]+"   "+str(values[i])
				if difficulty=="Custom":
					action(desc+"   +",func():
						custom_rules[i]+=[200,10,20,10,25][i]
						if custom_rules[i]>[3500,100,200,160,200][i]: custom_rules[i]=[1100,30,20,60,25][i]
						open_menu("new"))
				else: note(desc)
			action("Код старта   %d  ·  сменить"%world_number,func(): world_number=randi_range(1,999999); open_menu("new"))
			action("Начать партию",start.bind(true),GOLD)
			action("Назад",cancel_new)
		"build":
			if s.has("grid"):
				note(sim.Foundation.dashboard(sim),GOLD)
			if s.get("v2",false) and not s.stats.acquired:
				note("Для первого исследования постройте хранилище, лабораторию и офис RSC. Нужен исследователь с допуском 4. Примите SCP-500 в распоряжениях.",ICE,15)
			if s.get("v2",false): action("Поверхность",open_menu.bind("surface"))
			var plans=s.get("plans",{})
			if plans:
				action("Запустить все чертежи",func(): done(sim.Planning.activate(sim,plans.keys()),"build"))
			for pos in plans:
				var draft=plans[pos]
				note("%s  %s  /  %s"%[C.ROOMS[draft.kind][0],pos,money(draft.cost)])
				action("Заказать",func(): done(sim.Planning.activate(sim,[pos]),"build"))
				action("Перенести",move_draft.bind(pos))
				action("Убрать чертёж",func(): sim.Planning.discard(sim,pos); open_menu("build"); view.queue_redraw())
			for pos in s.get("projects",{}):
				var job=s.projects[pos]
				note("%s  %s  •  %d%%\n%s"%[C.ROOMS[job.kind][0],pos,100*job.work/job.duration,job.status])
				action("Отменить заказ",func(): sim.Infra.cancel(sim,pos); open_menu("build"))
			var groups=sim.Site.SECTIONS if s.get("v2",false) else C.SECTIONS
			for group in groups:
				var picture = "control" if group=="admin" else group
				var btn = action(groups[group],show_section.bind(group),view.art.accent(group if group in C.CLASSES else "admin"))
				btn.icon = view.art.tiles[picture]
				btn.add_theme_constant_override("icon_max_width",86)
				btn.custom_minimum_size.y = 62
				btn.add_theme_font_size_override("font_size",19)
				btn.add_theme_constant_override("h_separation",16)
		"modules":
			var tint = view.art.accent(section if section in C.CLASSES else "admin")
			action("‹   Разделы    /    "+(sim.Site.SECTIONS if s.get("v2",false) else C.SECTIONS)[section],open_menu.bind("build"),tint)
			var options = []
			if s.get("v2",false):
				options=sim.Site.GROUPS[section]
			elif section not in C.CLASSES:
				for kind in C.ROOMS:
					if kind != "entry" and sim.sector(kind)=="admin" and sim.ops.O.TYPES.get(kind,"admin")==section:
						options.append(kind)
			else:
				options = [section,section+"_hall","gate"]
			for kind in options:
				var r = C.ROOMS[kind]
				var title = ("Камера " if kind in C.CLASSES else "") + r[0]
				if s.get("v2",false) and kind=="safe": title="Камера содержания"
				var btn = action("%s   %s" % [title,money(r[1])],prepare.bind(kind),tint)
				btn.icon = view.art.tiles[kind]
				btn.add_theme_constant_override("icon_max_width",55)
				btn.add_theme_font_size_override("font_size",16)
			if section in C.CLASSES and not s.get("v2",false):
				note("Поставьте шлюз на границе. Камеры и коридоры одного класса образуют общую зону.")
		"place":
			var r = C.ROOMS[mode]
			if s.get("v2",false) and mode=="safe":
				r=r.duplicate()
				r[0]="Камера содержания"
				r[4]="Оснащение по проекту SCP"
			var error = sim.Infra.validate(sim,chosen,mode,span,floors,s.get("v2",false),moving_plan) if s.get("core",false) else sim.check(chosen,mode)
			if s.get("core",false) and mode not in ["gate","lift","stairs","hall","safe_hall","euclid_hall","keter_hall"]:
				var sizes=row()
				if s.get("v2",false):
					button(sizes,"−",func(): span=maxi(1,span-1); open_menu("place"))
					label(sizes," %d × %d "%[span,floors])
					button(sizes,"+",func(): span=mini(8,span+1); open_menu("place"))
					if mode in C.CLASSES:
						action("Этажей вверх   %d   ›"%floors,func(): floors=1+floors%3; open_menu("place"))
				for n in (0 if s.get("v2",false) else 3):
					var pick=button(sizes,["Мал.","Сред.","Бол."][n],func(): span=n+1; open_menu("place"),GOLD if n+1==span else ICE)
					pick.disabled=s.science<sim.K.EXPAND[n]
				if s.get("v2",false) and not error and not sim.unlimited and s.cash<r[1]*span*floors: note("Средств хватит только на чертёж",RED)
				if not s.get("v2",false): note("Размер %d   •   наука %d   /   пороги 5 и 15"%[span,s.science])
			view.preview_height=floors
			view.preview_span=span
			view.preview = chosen
			view.valid = not error
			reveal_cell()
			note("%s   •   %s" % [r[0],money(r[1]*span*floors)],GOLD,19)
			note(r[4]+"   /   $%d в день" % (r[2]*span))
			note(error if error else "Позиция %d, %d подходит" % [chosen.x,chosen.y],RED if error else ICE)
			if s.get("v2",false):
				action("Сохранить чертёж" if moving_plan==null else "Перенести сюда",func(): done(sim.Planning.draft(sim,chosen,mode,span,floors,moving_plan),"build","Чертёж сохранён"))
			if moving_plan==null: action("Построить",func(): done(sim.build(chosen,mode,span,floors),"","Заказ принят"))
			action("Другой модуль",open_menu.bind("modules"))
		"room":
			room_info()
		"remove":
			note("Снести модуль №%d? Возврат %s" % [s.rooms[chosen].id,money(C.ROOMS[s.rooms[chosen].kind][1]*C.REFUND)])
			action("Подтвердить снос",func(): done(sim.demolish(chosen),"","Модуль снят"),RED)
			action("Отмена",open_menu.bind("room"))
		"hire":
			if s.get("v2",false):
				var auto=s.recruit.get(hiring,0)
				action("Автонаём   •   "+("до %d"%auto if auto else "выкл."),func(): cycle_recruit(hiring,auto))
				if s.get("alpha",false):
					action("Мин. ранг • "+sim.HR.RANKS[s.min_rank-1],func(): s.min_rank=1+s.min_rank%4;open_menu("hire"))
					action("Резерв $%d"%s.recruit_floor,func(): s.recruit_floor=(s.recruit_floor+4000)%24000;open_menu("hire"))
				else: note("Junior и выше • остаток от $%d"%sim.HR.AUTO_FLOOR)
			for i in sim.HR.pool(sim):
				var candidate=sim.Roster.profile(sim,hiring,s.candidate+i)
				if s.get("v2",false):
					if s.get("alpha",false): note("Оклад $%d • %s"%[roundi(C.STAFF[hiring][2]*(1+0.12*(candidate.qualification-1)))," · ".join(candidate.traits)])
					note("ISD • "+s.screens.get(candidate.file,"Проверка не проведена"))
					note("№%d   /   %d лет   /   %s"%[candidate.file,candidate.age,sim.HR.RANKS[candidate.qualification-1]],GOLD)
				note("%s  •  квалификация %d\n%s\nДопуск %d  /  класс %s  /  смена %d"%[candidate.name,candidate.qualification,candidate.specialty,candidate.clearance,candidate.class_id,candidate.shift+1])
				action("Нанять  •  "+money(C.STAFF[hiring][3]),func(): done(sim.Roster.hire(sim,hiring,i),"staff"))
			action("Назад",open_menu.bind("staff"))
		"staff":
			if s.get("alpha",false): Terminal.draw(self,key)
			if s.get("v2",false): action("Личный состав и задачи",open_menu.bind("duty"))
			if s.get("v2",false): note("Койки  %d / %d"%[s.residents,s.beds],RED if s.beds<s.residents else GOLD)
			for role in C.STAFF:
				if role!="mtf" and not (s.get("alpha",false) and role=="d"):
					staff_line(role)
			note("Подготовка охраны   /   "+money(C.TRAIN),GOLD)
			for i in 3:
				train_line(i)
		"orders":
			note("Доверие %d / 100   •   Наука %d"%[s.trust,s.science],GOLD)
			if not s.orders:
				note("Все распоряжения выполнены")
			for id in s.orders:
				var order=s.orders[id]
				var req=sim.K.SUPPLY[id]
				note(("ОБЯЗАТЕЛЬНО • " if order.mandatory else "")+("Обнаружен " if order.field else "Перевод ")+"SCP-"+id,GOLD)
				note("%s ×%d  •  %s\nПодготовка %d с  /  %s\n%s"%[C.OBJECTS[id][0].to_upper(),req[1],req[4],maxi(0,ceili(order.due-s.time)),money(C.OBJECTS[id][2]),order.status])
				if id=="871":
					note("Обязательны видеонаблюдение на этаже и класс D.")
				if s.get("v2",false):
					var spec=sim.Site.DESIGN[id]
					note("%s • %d × %d • %s\n%s"%[spec[0],spec[2],spec[3],sim.Planning.NAMES[spec[4]-1],sim.Planning.SHIELDS.get(spec[5],"Стандартное оснащение")])
					action("Проект • "+C.ROOMS[spec[1]][0],open_design.bind(id))
				elif id=="012":
					note("Допустима ячейка хранилища уровня 2.")
				action("Открыть досье",card.bind(id))
				if not order.accepted:
					action("Принять распоряжение",func(): done(sim.Foundation.accept(sim,id),"orders"))
			action("Обновить",open_menu.bind("orders"))
		"surface":
			for k in sim.Perimeter.UPGRADES:
				var data=sim.Perimeter.UPGRADES[k]
				note(data[2])
				if k in s.surface: note(data[0]+" • готово",GOLD)
				else: action(data[0]+"   "+money(data[1]),func(): done(sim.Perimeter.buy(sim,k),"surface"))
		"duty":
			for a in s.people:
				var duty=s.tasks.get(a.id,{})
				action("№%d   %s   /   %s"%[a.id,a.name,C.STAFF[a.role][0]],inspect_person.bind(a.id))
				note(duty.get("label","Патруль" if a.role=="guard" else "Дежурство")+"  "+duty.get("reason",""))
		"market":
			note("MC&D   /   "+("торги до %d с"%s.market if s.market>s.time else "следующее окно через %d с"%(sim.Relations.PERIOD-int(s.time)%sim.Relations.PERIOD)),GOLD)
			for id in C.OBJECTS:
				if id in s.deals:
					note("SCP-"+id+" • ожидает места и бюджета")
					action("Отменить заказ",func(): s.deals.erase(id); open_menu("market"))
				elif id in s.sales:
					note("SCP-"+id+" • передача")
				elif s.market>s.time:
					var owned=sim.locate(id)!=sim.NONE
					if owned and s.credited.get(id)=="sold": continue
					var title=("Продать без санкции " if owned else "Заказать ")+"SCP-"+id+"  "+money(sim.Relations.price(sim,id,owned))
					action(title,func(): done(sim.Relations.sell(sim,id) if owned else sim.Relations.buy(sim,id),"market"),RED if owned else ICE)
			note("Несанкционированная передача грозит потерей доверия O5. Покупка оплачивается при размещении.")
			action("Обновить",open_menu.bind("market"))
		"scp":
			if s.get("v2",false): action("Внешние предложения",open_menu.bind("market"))
			if s.get("core",false):
				action("Распоряжения Фонда",open_menu.bind("orders"),GOLD)
			action("Исследования и отчёты",open_menu.bind("research"),GOLD)
			for id in C.OBJECTS:
				var p = sim.locate(id)
				var line=action("  SCP-%s       %-7s     %s" % [id,C.OBJECTS[id][0].to_upper(),"НА БАЗЕ" if p != sim.NONE else money(C.OBJECTS[id][2])],card.bind(id),view.art.accent(C.OBJECTS[id][0]))
				line.alignment=HORIZONTAL_ALIGNMENT_LEFT
				line.icon=view.art.tiles[id]
				line.add_theme_constant_override("icon_max_width",57)
				line.add_theme_font_size_override("font_size",15)
		"card":
			dossier()
		"finance":
			if s.get("v2",false): action("Приоритет сети • "+sim.Logistics.FOCUS[s.priority_power],cycle_power)
			finance_text = note("",Color.WHITE,18)
			cutoff_text = note("",GOLD)
			update_finances()
			if s.get("alpha",false): Terminal.draw(self,key)
		"control":
			if s.get("alpha",false): note(sim.Campaign.readiness(sim))
			if s.has("grid"):
				note(sim.Foundation.dashboard(sim),GOLD)
			if s.get("v2",false):
				note("Известность %.1f   /   постоянная %.1f   •   текущая %.1f"%[sim.Intel.exposure(s),s.permanent,s.temporary])
				note("Недовольство класса D   %.0f%%"%s.get("unrest",0))
				if sim.controls: action("Открыть все секторы" if s.locked else "Закрыть все секторы",lock_all)
			action("Оценка и журнал",open_menu.bind("journal"),GOLD)
			if not sim.controls:
				if s.alert:
					action("Отбой общей тревоги",command.bind("alert"),RED)
				note("Для ручного реагирования постройте центр управления. Охрана действует автоматически.")
			else:
				action("Световая сирена   "+("ВКЛ" if s.siren else "ВЫКЛ"),command.bind("siren"))
				for code in sim.ops.O.ALARMS:
					if code!="alert" and s.get("core",false):
						continue
					alarm_buttons[code]=action(sim.ops.O.ALARMS[code],command.bind(code),RED)
				refresh_alarms()
				action("Вызвать МОГ  •  "+money(C.CALL),command.bind("call"))
				note("Локальная тревога на этаже включается автоматически. Общая останавливает опыты и стройку. МОГ доступна при ЧС.")
				note("Эпсилон-11 «Девятихвостая лиса»\nПрибытие через 10 с, смена 65 с.")
				var zones = []
				for p in sim.cells:
					var z = s.rooms[p].zone
					if z and not z in zones:
						zones.append(z)
						action("№%d   %s   /   %s" % [z,sim.ops.O.DEPTS[sim.ops.sector(sim,p)],"Открыть" if sim.blocked(p) else "Закрыть"],command.bind("lock",z),GOLD)
			for line in s.log:
				note(line)

func cycle_recruit(role,n):
	if n>=maxi(1,sim.slots[role]): sim.s.recruit.erase(role)
	else: sim.s.recruit[role]=n+1
	open_menu("hire")

func staff_line(role):
	if role in sim.Site.DEPT and sim.s.get("v2",false):
		note("%s   /   %s"%[sim.Site.DEPT[role][0],sim.Site.DEPT[role][1]],GOLD)
	var data = C.STAFF[role]
	note("%s   %d / %d    •    $%d в день" % [data[0],sim.counts[role],sim.slots[role],data[2]])
	var line = row()
	button(line,"−",func(): done(sim.staff(role,false),"staff"),RED,false)
	button(line,"Нанять   "+money(data[3]),func(): hiring=role; open_menu("hire"))

func room_info():
	var r = sim.s.rooms[chosen]
	var d = C.ROOMS[r.kind]
	view.preview = chosen
	view.valid = true
	reveal_cell()
	note("%s   /   №%d    ур. %d" % ["Камера" if sim.s.get("v2",false) and r.kind=="safe" else d[0],r.id,r.level],GOLD,19)
	if sim.s.get("v2",false): note(sim.Site.TITLES.get(r.kind,"Инфраструктура"),ICE,14)
	note(d[4])
	if r.get("width",1)>1 or r.get("height",1)>1: note("Габариты %d × %d"%[r.width,r.height])
	note("Мест %d   •   $%d в день" % [sim.capacity(r),d[2]*(1+0.2*(r.level-1))])
	if r.has("parent"):
		var parent=r.parent
		action("К основному модулю",select_cell.bind(parent))
	if r.broken:
		note("Повреждение • ожидает ремонта",RED)
	if sim.s.get("core",false) and (r.kind in C.CLASSES or r.kind=="vault"):
		action("Распоряжения Фонда",open_menu.bind("orders"))
		if r.scp and r.kind=="vault":
			action("SCP-"+r.scp,card.bind(r.scp))
	if r.scp:
		action("К исследованиям",open_menu.bind("research"))
	if r.zone:
		if sim.controls:
			action("Открыть зону" if sim.blocked(chosen) else "Закрыть зону",command.bind("lock",r.zone),GOLD)
		note("Зона %d   •   %s" % [r.zone,"закрыта" if sim.blocked(chosen) else "доступна"])
		if r.scp:
			action("SCP-"+r.scp,card.bind(r.scp))
		elif not sim.s.get("core",false):
			for id in C.OBJECTS:
				if C.OBJECTS[id][0] == r.kind and sim.locate(id) == sim.NONE:
					order_line(id)
	live=note(live_text())
	if sim.s.get("v2",false):
		note("Сектор • "+sim.ops.O.DEPTS[r.dept])
		if not r.has("parent") and r.kind!="entry":
			var limit=sim.Planning.CAP[r.strength-1]
			note("%s  %d/%d"%[sim.Planning.NAMES[r.strength-1],r.get("structure",limit),limit])
			if r.strength<4:
				action("Усилить   "+money(sim.Planning.COST[r.strength]*r.get("width",1)),func(): done(sim.Planning.change(sim,chosen,"strength"),"room"))
			if r.kind in ["safe","vault"]:
				for protection in ["cognitive","bio","lock"]:
					if protection in r.get("shields",[]): note(sim.Planning.SHIELDS[protection]+" • установлено")
					else: action(sim.Planning.SHIELDS[protection]+"   "+money(sim.Planning.SHIELD_COST),func(): done(sim.Planning.change(sim,chosen,protection),"room"))
			if r.kind not in ["lift","gate","stairs","vault"] and r.get("width",1)<8:
				action("Расширить   "+money(d[1]*r.get("height",1)),func(): done(sim.Planning.change(sim,chosen,"extend"),"room"))
		note("%s   /   допуск %d   /   АКБ %.0f с"%[sim.Access.type_of(sim,r),r.access,r.battery])
	else: action("Изменить сектор",open_menu.bind("dept"))
	if r.scp:
		note("Научный допуск %d   /   %s"%[sim.K.CLEAR[r.scp],sim.K.SUPPLY[r.scp][4]])
	if r.kind=="shelter" and not r.broken:
		action("Разгерметизировать" if r.get("isolated",false) else "Изолировать",toggle_field.bind("isolated"))
	for a in sim.s.people:
		if a.pos==chosen and a.hp>0:
			action("№%d  •  "%a.id+C.STAFF[a.role][0],inspect_person.bind(a.id))
	if r.kind == "entry":
		action("Меню партии",open_menu.bind("system"))
		return
	if r.scp and sim.s.get("knowledge",{}).get(r.scp,0)>0:
		note(sim.K.SUPPLY[r.scp][5]+(" • установлено" if r.level>1 else " • доступно"),GOLD)
	if r.level < 3 and not r.has("parent"):
		action("Улучшить   "+money(sim.cost(r)),func(): done(sim.upgrade(chosen),"room"))
	action("Снести",open_menu.bind("remove"),RED)

func order_line(id):
	action("SCP-%s    %s" % [id,money(C.OBJECTS[id][2])],func(): done(sim.acquire(id,chosen),"room"))

func train_line(i):
	action(["Вооружение","Защита","Скорость"][i]+"   %d/3" % sim.s.training[i],func(): done(sim.Response.train(sim,i),"staff"))

func lock_all():
	var opening=not sim.s.locked.is_empty()
	var visited={}
	for r in sim.s.rooms.values():
		if r.zone and r.zone not in visited and sim.s.locked.has(r.zone)==opening:
			visited[r.zone]=true
			var issue=sim.Response.command(sim,"lock",r.zone)
			if issue: sim.ops.log_event(sim,issue)
	open_menu("control")

func command(key,zone=0):
	done(sim.Response.command(sim,key,zone),"control")

func go_to_event():
	close()
	var targets = sim.s.events.values()
	if sim.s.raiders:
		targets.push_front(sim.s.raiders[0])
	if targets:
		var target = targets[selected_event%targets.size()]
		selected_event = (selected_event+1)%targets.size()
		if target.get("approach",0)>0:
			view.focus_approach()
		else:
			view.focus_at(target.pos)
	elif sim.s.debt > 0 or sim.s.get("recovery",0)>0:
		open_menu("finance")
	else:
		open_menu("control")

func cycle_power():
	sim.s.priority_power=(sim.s.priority_power+1)%sim.Logistics.FOCUS.size()
	sim.Infra.power(sim)
	open_menu("finance")

func update_finances():
	var net = sim.income-sim.expense
	finance_text.text = "За сутки     %+d $\n\nДоходы    +%s\nФонд и объекты    %s\nИсследования    %s\n\nРасходы    −%s\nЗарплаты    %s\nПомещения и SCP    %s" % [net,money(sim.income),money(sim.income-sim.research),money(sim.research),money(sim.expense),money(sim.wages),money(sim.expense-sim.wages)]
	cutoff_text.text = (sim.Foundation.dashboard(sim) if sim.s.has("grid") else "")+("\nДо нуля %.1f дн."%maxf(0,-sim.s.cash/net) if net<0 else "\nПоток неотрицательный")

	if sim.s.get("v2",false): finance_text.text+=sim.Logistics.info(sim.s)

func reveal_cell():
	var point=Vector2(chosen)*view.TILE
	var wide=page=="place" and (span>1 or floors>1)
	if wide:
		point+=Vector2((span-1)*(-1 if chosen.x<0 else 1),1-floors)*view.TILE*0.5
		view.zoom=minf(view.zoom,minf((panel.position.x-48)/(view.TILE.x*span),(size.y-170)/(view.TILE.y*floors)))
	var pt = (point-view.center)*view.zoom+size/2
	var margin = view.TILE*view.zoom*0.5
	if wide or pt.x+margin.x>panel.position.x or pt.x<margin.x or pt.y<80+margin.y or pt.y>size.y-80-margin.y:
		view.center=point+Vector2((size.x-panel.position.x)*0.5/view.zoom,0)
		view.clamp_camera(false)

func dev_money():
	if OS.is_debug_build():
		sim.s.cash += C.START
		done("","dev")

func dev_routes():
	if OS.is_debug_build():
		view.debug_routes = not view.debug_routes
		done("","dev")

func dev_staff():
	if OS.is_debug_build():
		sim.s.cash += C.STAFF.guard[3]
		var error = sim.staff("guard")
		if error:
			sim.s.cash -= C.STAFF.guard[3]
		done(error,"dev")

func dev_breach(id):
	if OS.is_debug_build():
		done(sim.Inc.breach(sim,id),"dev")

func dev_raid():
	if OS.is_debug_build():
		done(sim.Raid.launch(sim),"dev")

func dossier():
	var record=Files.RECORDS[subject]
	var data=C.OBJECTS[subject]
	var p=sim.locate(subject)
	var first=row()
	label(first,"SCP-"+subject,INK,26,true)
	var stamp=label(first,"  "+data[0].to_upper()+"  ",Color.WHITE,16)
	var oxblood=Color("86382b")
	stamp.add_theme_color_override("font_color",oxblood)
	var border=surface(Color.TRANSPARENT,oxblood)
	border.set_border_width_all(2)
	stamp.add_theme_stylebox_override("normal",border)
	var core=sim.s.get("core",false)
	var hidden=core and subject in ["012","871"] and not sim.s.knowledge.get(subject,0)
	if not hidden:
		var cover=TextureRect.new()
		cover.texture=view.art.frames[subject][0]
		cover.custom_minimum_size.y=112
		cover.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cover.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		list.add_child(cover)
		if subject in ["500","871","018"]:
			var sample=AtlasTexture.new()
			sample.atlas=view.art.details
			sample.region=Rect2(70+view.art.OBJECTS.find(subject)*25,22,24,20)
			var inset=TextureRect.new()
			inset.texture=sample
			inset.position=Vector2(7,4)
			inset.size=Vector2(72,60)
			cover.add_child(inset)
	intel=note(archive_status(),oxblood,15)
	if core:
		var req=sim.K.SUPPLY[subject]
		note("Размер от %d  /  %s\n%s"%[req[1],req[4],sim.Foundation.findings(sim,subject)],INK)
		if sim.s.knowledge.get(subject,0):
			note("Модернизация • "+req[5],oxblood)
	note("Неполное досье" if hidden else record[0],INK,17)
	var rule=ColorRect.new()
	rule.color=Color("6b675a")
	rule.custom_minimum_size.y=1
	list.add_child(rule)
	note("ОПИСАНИЕ",oxblood,14)
	note("Нужен первый опыт" if hidden else record[1],INK,16)
	note("ОСОБЫЕ УСЛОВИЯ СОДЕРЖАНИЯ",oxblood,14)
	note(sim.K.SUPPLY[subject][4] if hidden else record[2],INK,16)
	note("ПРОТОКОЛ ИССЛЕДОВАНИЯ",oxblood,14)
	note(Inspect.protocol(sim,subject),INK,15)
	var history=[]
	for entry in sim.s.log:
		if "SCP-"+subject in entry and history.size()<5: history.append(entry)
	if history:
		note("ИЗ ЖУРНАЛА",oxblood,14)
		note("\n".join(history),INK,14)
	note("ИНСТРУКЦИЯ ДИРЕКТОРУ",oxblood,14)
	if not hidden:
		note(record[3],INK,16)
	note("Фонд +$%d    /    камера −$%d за сутки"%[data[3],C.ROOMS[sim.Site.DESIGN[subject][1] if sim.s.get("v2",false) else data[0]][2]],INK,15)
	if subject in sim.s.events:
		note("НАРУШЕНИЕ СОДЕРЖАНИЯ",oxblood)
	elif subject in sim.s.stolen:
		note("У НАПАДАЮЩИХ",oxblood)
	if p==sim.NONE:
		if core:
			button(footer,"Распоряжения",open_menu.bind("orders"))
			return
		button(footer,"Получить   "+money(data[2]),func(): done(sim.acquire(subject),"scp"))
	else:
		if core:
			note("Архив • УЗЕЛ 07",INK,13)
		else:
			note("Риск за проверку   %.1f%%"%(100*sim.Inc.risk(sim,subject)),INK)
		button(footer,"К камере   /   №%03d"%sim.s.rooms[p].id,func(): view.focus_at(p); close())

var gauges={}
var intel: Label

func look_at_agent(track):
	var pose=view.motion.poses.get(person_id)
	if not pose:
		message("Сотрудник недоступен")
		return
	view.follow=person_id if track else 0
	view.zoom=maxf(7,view.zoom)
	view.center=(pose.at(view.motion.alpha)-Vector2(0,13))/view.PX
	view.clamp_camera(false)
	close()

func identity():
	var a=sim.ops.people.get(person_id)
	if not a:
		for unit in sim.s.people:
			if unit.id==person_id: a=unit
	if not a:
		note("Сотрудник выбыл",RED)
		return
	var line=row()
	var photo=TextureRect.new()
	photo.texture=view.Crew.portrait(a.role,a.id)
	photo.custom_minimum_size=Vector2(70,80)
	photo.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	line.add_child(photo)
	var names=VBoxContainer.new()
	line.add_child(names)
	label(names,"№ %03d   /   %s"%[a.id,a.get("name","—")],GOLD,16)
	label(names,C.STAFF[a.role][0],ICE,15)
	if sim.s.get("v2",false):
		if a.role in sim.Site.DEPT: note("%s • %s"%[sim.Site.DEPT[a.role][0],sim.Site.DEPT[a.role][1]])
		note("%s   /   смена %d   /   %d лет"%[sim.HR.RANKS[a.qualification-1],a.shift+1,a.age])
		if a.role in ["rapid","guard"]: note("Экипировка • уровень %d"%a.get("gear",0))
	label(names,"Класс %s    Допуск %d"%[a.get("class_id","—"),a.get("clearance",0)],ICE,14)
	var actions=row()
	button(actions,"К сотруднику",look_at_agent.bind(false))
	button(actions,"Следовать",look_at_agent.bind(true),GOLD)
	if a.has("specialty"):
		note("%s  /  смена %d\nКвалификация %d   •   опыт %d"%[a.specialty,a.shift+1,a.qualification,a.experience],ICE,14)
	if a.has("traits"):
		note(" · ".join(a.traits))
		note("Интеллект %d • дисциплина %d\nЛояльность %d • подготовка %d\nСтойкость %d • недовольство %d%%\nОклад $%d • связи %d"%[a.intellect,a.discipline,a.loyalty,a.fitness,a.composure,a.discontent,sim.People.pay(sim,a),a.bonds.size()])
		for stamp in sim.s.records.get(a.id,{}).get("history",[]).slice(-4): note("%d с • %s"%stamp,ICE,14)
	note("СОСТОЯНИЕ",GOLD,13)
	for key in ["hp","hunger","fatigue","stress"]+([] if sim.s.get("v2",false) else ["hygiene"]):
		if key not in a: continue
		var bar_row=row()
		var icon=TextureRect.new()
		icon.texture=view.art.glyph(key)
		bar_row.add_child(icon)
		var title=label(bar_row,{"hp":"Здоровье","hunger":"Голод","fatigue":"Усталость","stress":"Стресс","hygiene":"Загрязнение"}[key],ICE,14)
		title.custom_minimum_size.x=80
		var gauge=ProgressBar.new()
		gauge.show_percentage=false
		gauge.max_value=sim.ops.maximum(sim,a) if key=="hp" else 100
		gauge.size_flags_horizontal=SIZE_EXPAND_FILL
		gauge.size_flags_vertical=SIZE_SHRINK_CENTER
		gauge.custom_minimum_size=Vector2(42,8)
		gauge.add_theme_stylebox_override("background",surface(Color("142128"),Color("142128")))
		gauge.add_theme_stylebox_override("fill",surface(Color("81c6ab"),Color("81c6ab")))
		bar_row.add_child(gauge)
		var value=label(bar_row,"",ICE,13)
		value.custom_minimum_size.x=50
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		gauges[key]=[gauge,value]
	note("НАЗНАЧЕНИЕ",GOLD,13)
	live=note(live_text(),ICE,15)
	update_identity()

func update_identity():
	var a=sim.ops.people.get(person_id)
	if not a:
		for key in gauges:
			gauges[key][0].value=0
			gauges[key][1].text="—"
		return
	for key in gauges:
		var gauge=gauges[key][0]
		gauge.value=a.get(key,0)
		var risk=1-gauge.ratio if key=="hp" else gauge.ratio
		gauge.modulate=Color("ff876f") if risk>0.72 else Color.WHITE
		gauges[key][1].text=str(ceili(gauge.value))+("/%d"%gauge.max_value if key=="hp" else "")

func archive_status():
	var s=sim.s
	var p=sim.locate(subject)
	if p==sim.NONE: return "ВНЕ КОМПЛЕКСА"
	var r=s.rooms[p]
	var lines=["Модуль №%03d    /    ур. %d"%[r.id,r.level]]
	lines.append("Сеть • "+("есть питание" if r.get("powered",true) else "нет питания"))
	lines.append("Оборудование • "+sim.ops.O.WEAR[r.wear])
	if subject in s.events: lines.append("ЧС • "+s.events[subject].get("cause",""))
	elif subject in s.stolen: lines.append("Идёт похищение")
	elif r.get("fault",""): lines.append(r.fault)
	else: lines.append("Условия соблюдены")
	if s.study and s.study.id==subject: lines.append("Опыт • "+sim.ops.O.STAGES[s.study.stage])
	return "\n".join(lines)

func toggle_section():
	if view.cutaway:
		view.cutaway.queue_free()
		view.cutaway=null
	else:
		view.cutaway=preload("res://scenes/section.tscn").instantiate()
		view.cutaway.view=view
		add_child(view.cutaway)
	view.queue_redraw()
	close()

func options():
	action("Вид 2D" if view.cutaway else "Разрез 2.5D  ·  F6",toggle_section)
	note("ИНФОРМАЦИОННЫЙ СЛОЙ   /   L",GOLD,14)
	for i in view.LAYERS.size():
		action(("•  " if i==view.layer else "")+view.LAYERS[i],set_layer.bind(i),GOLD if i==view.layer else ICE)
	note("ГРАФИКА",GOLD,14)
	for i in 3:
		action(("•  " if i==view.quality else "")+["Низкое","Среднее","Высокое"][i],set_quality.bind(i))
	action("Слабые вспышки   "+("ВКЛ" if view.dim else "ВЫКЛ"),func(): view.dim=not view.dim; store_options(); open_menu("options"))
	action("Обзор комплекса   /   F2",overview)
	note("Вернуть интерфейс — H или касание тремя пальцами",ICE,14)
	action("Скрыть интерфейс   /   H",hide_ui,GOLD)
	if view.follow: action("Прекратить слежение",func(): view.follow=0; close())

func set_layer(index):
	view.layer=index
	close()
	message(view.LAYERS[index])

func set_quality(index):
	view.quality=index
	store_options()
	open_menu("options")

func store_options():
	if testing: return
	var cfg=ConfigFile.new()
	cfg.set_value("visual","quality",view.quality)
	cfg.set_value("visual","dim",view.dim)
	cfg.save("user://visual.cfg")

func overview():
	close()
	view.follow=0
	var bounds=Rect2i(Vector2i.ZERO,Vector2i.ONE)
	for p in sim.cells:
		bounds=bounds.merge(Rect2i(p,Vector2i.ONE))
	view.zoom=minf((view.size.x-32)/(bounds.size.x*view.TILE.x),(view.size.y-128)/(bounds.size.y*view.TILE.y))
	view.zoom=minf(4.0,view.zoom)
	view.center=(Vector2(bounds.position)+(Vector2(bounds.size)-Vector2.ONE)*0.5)*view.TILE
	view.clamp_camera(false)

func hide_ui():
	if page in ["start","end","new"]: return
	close()
	hud.visible=not hud.visible
	view.no_hud=not hud.visible
	view.queue_redraw()
