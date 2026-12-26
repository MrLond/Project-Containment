extends RefCounted

static func draw(ui,key):
	var m=ui.sim
	var s=m.s
	match key:
		"director":
			ui.action("Финансы и помощь",ui.open_menu.bind("finance"))
			ui.action("Поставки и переводы",ui.open_menu.bind("orders"))
			ui.action("Контакты и разведка",ui.open_menu.bind("market"))
			ui.action("Хроника",ui.open_menu.bind("journal"))
			ui.note("РЕШЕНИЯ   /   %d с"%s.time,ui.GOLD)
			if s.warning: ui.note("O5 • восстановите доверие до 15 за %d с"%maxi(0,s.warning-s.time),ui.RED)
			for code in s.mandates:
				var t=s.mandates[code]
				ui.note("%s • SCP-%s\nОсталось %d с • выполнено %d с\nУспех +10 и $550 • срыв −12"%[t.reason,t.id,maxi(0,t.due-s.time),t.progress])
				ui.action("К объекту",ui.card.bind(t.id))
			for id in s.requests:
				var r=s.requests[id]
				ui.note("RSC  /  SCP-%s • эксперимент\n%s • %s\nГруппа %s • доступ %d → %d\nРиск травмы %.0f%% • %d с до истечения\nБез согласия протокол на паузе"%[id,r.office,r.state,str(r.members),r.base,r.level,100*m.ops.O.PROTOCOLS[id][9],maxi(0,r.due-s.time)],ui.GOLD)
				if r.state in ["Решение директора","Отложено"]:
					for option in ["Выдано","Отклонено","Отложено"]:
						ui.action({"Выдано":"Одобрить","Отклонено":"Отклонить","Отложено":"Отложить"}[option],func():ui.done(m.Permits.decide(m,id,option),"director"))
				elif r.state in ["Отклонено","Просрочено"]:
					ui.action("Повторить проверку",func():ui.done(m.Permits.decide(m,id,"Повторить"),"director"))
			ui.note(m.Campaign.readiness(m))
			ui.action("Обновить",ui.open_menu.bind(key))
		"orders":
			for id in m.C.OBJECTS:
				var p=m.locate(id)
				var spec=m.Site.DESIGN[id]
				ui.note("SCP-"+id+"   /   "+m.C.OBJECTS[id][1],ui.GOLD,18)
				if id in s.shipments:
					var j=s.shipments[id]
					ui.note("%s • %d с до КПП • оплачено $%d"%[j.reason,maxi(0,j.due-s.time),j.paid])
				elif p==m.NONE:
					var field=id in s.orders
					ui.note(("Полевой отдел • ещё %d с • отказ нейтрален"%maxi(0,s.orders[id].due-s.time) if field else "Запрос Site Director")+"\n%s • %d × %d • %s\nCNT и SECR • путь %d с"%[spec[0],spec[2],spec[3],m.Planning.SHIELDS.get(spec[5],"штатно"),m.Rules.TRANSPORT])
					var reason=m.Transfers.obstruction(m,id,m.Transfers.target(m,id))
					if reason: ui.note(reason,ui.RED)
					ui.action("Проект места содержания",ui.open_design.bind(id))
					ui.action(("Принять" if field else "Запросить")+"   $%d"%m.C.OBJECTS[id][2],func():ui.done(m.Transfers.order(m,id,"field" if field else "request"),"orders"))
					if field: ui.action("Отказаться",func():s.orders.erase(id);ui.open_menu("orders"))
				else:
					ui.action("Передать другому комплексу",func():ui.done(m.Transfers.order(m,id,"send"),"orders"))
				ui.action("Досье",ui.card.bind(id))
			ui.action("Обновить",ui.open_menu.bind(key))
		"research":
			ui.live=ui.note(ui.live_text(),ui.GOLD)
			ui.action("Права группы • терминал",ui.open_menu.bind("director"))
			ui.action("Политика • "+m.Discovery.POLICIES[s.policy],func():s.policy=(s.policy+1)%3;ui.open_menu(key))
			ui.action("Автоопыты • "+("да" if s.auto else "нет"),func():s.auto=not s.auto;s.priority="";ui.open_menu(key))
			for p in m.chambers:
				var id=s.rooms[p].scp
				if not id: continue
				var rank=s.priorities.get(id,2)
				ui.note("SCP-%s • %s • открытий %d/2"%[id,m.C.OBJECTS[id][1],s.knowledge.get(id,0)])
				ui.action("Приоритет • "+m.Discovery.PRIORITIES[rank],func():s.priorities[id]=(rank+1)%5;m.ops.dirty=true;ui.open_menu(key))
				if rank: ui.action("Назначить",func():ui.done(m.ops.Research.request(m,id),key))
			ui.note("ПРОЕКТЫ    /    RSC",ui.GOLD)
			for t in s.tech: ui.note("%s • %.1f с • %s • %s"%[m.Discovery.TECH[t.key][0],t.work,"оплачено" if t.paid else "ожидает",t.reason])
			for code in m.Discovery.TECH:
				var data=m.Discovery.TECH[code]
				ui.note("%s • %d с • %s\n%s\n%s"%[data[0],data[2],m.C.ROOMS[data[4]][0],data[7],m.Discovery.need(s,code)])
				if code in s.projects_done: ui.note("Внедрено",ui.GOLD)
				else: ui.action("В очередь   $%d"%data[1],func():ui.done(m.Discovery.queue(m,code),key))
			for name in s.facts: ui.note("%s • SCP-%s • %d с"%[name,s.facts[name].source,s.facts[name].time])
			ui.action("Обновить",ui.open_menu.bind(key))
		"finance":
			ui.note("ФИНАНСИРОВАНИЕ   /   O5",ui.GOLD)
			for why in m.Ledger.AID:
				ui.action(why+" • "+("на рассмотрении" if why in s.grants else "запрос"),func():ui.done(m.Ledger.ask(m,why),key))
			ui.note(m.Ledger.summary(m))
		"staff":
			var available=m.ops.Custody.available(m)
			var present=0
			var injured=0
			var shift=0
			for a in s.people:
				if a.get("approach",0)>0 or a.role=="d" or a.temp: continue
				present+=1
				if m.ops.health(m,a)<4: injured+=1
				elif not a.off and not a.get("fleeing",false): shift+=1
			ui.note("Внутри %d • в смене %d • ранены %d\nЗа периметром %d"%[present,shift,injured,s.away.size()])
			ui.note("Class-D • %d в блоке • квота +%d\nEC • %s • недовольство %.0f%%"%[m.counts.d,available,["штатно","предупреждение","снижена квота","поставки приостановлены"][s.ethics],s.get("unrest",0)],ui.GOLD)
			if s.ethics: ui.note("Потери D • пересмотр через %d с. Нужны охрана, места и недовольство ниже 50%%."%maxi(0,s.review-s.time))
			for j in s.convoys: ui.note("Конвой ×%d • %d с"%[j.count,maxi(0,j.due-s.time)])
			for n in range(1,available+1):
				ui.action("Заказать D ×%d   $%d • 15 с"%[n,n*m.C.STAFF.d[3]],func():ui.done(m.ops.Custody.order(m,n),key))
