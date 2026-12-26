extends RefCounted
const AID={"Расширение":4500,"Безопасность":2800,"Наука":3500,"Восстановление":8000}

static func post(m,amount,why,ref=""):
	var s=m.s
	s.cash+=amount
	if not s.get("alpha",false) or not amount: return
	if why=="Оклады": s.arrears+=minf(-amount,maxf(0,-s.cash))
	s.arrears=minf(s.arrears,maxf(0,-s.cash))
	s.ledger.append([s.time,why,amount,str(ref)])
	if s.ledger.size()>1500: s.ledger.pop_front()
	s.last_cash=s.cash

static func ask(m,why):
	var s=m.s
	if why not in AID or why in s.grants: return "Заявка уже принята"
	var last=s.funded.get(why,-300)
	if s.time-last<180: return "Ещё не истёк срок отчётности"
	if s.trust<25 and why!="Восстановление": return "Недостаточно доверия O5"
	var crisis=s.cash<0 or s.loss>10 or s.events or s.rooms.values().any(func(r): return r.broken)
	if why=="Восстановление" and not crisis: return "Нет подтверждённого кризиса"
	if not crisis and s.cash>15000: return "Достаточно собственных средств"
	s.grants[why]=s.time+6
	return ""

static func settle(m):
	var s=m.s
	if not m.unlimited:
		post(m,m.income/m.DAY,"Финансирование")
		post(m,-(m.expense-m.wages)/m.DAY,"Эксплуатация")
		post(m,-m.wages/m.DAY,"Оклады")
	for why in s.grants.keys():
		if s.time<s.grants[why]: continue
		var share=1.0 if s.trust>=65 else 0.5
		var amount=roundi(AID[why]*share*s.rules[4]/100.0)
		post(m,amount,"Субсидия",why)
		s.funded[why]=s.time
		s.grants.erase(why)
		m.ops.log_event(m,"O5 • "+why+" +$%d"%amount)
	if s.cash<0 and not s.get("deficit",false):
		m.ops.log_event(m,"Дефицит • сократите расходы или запросите помощь")
	s.deficit=s.cash<0

static func trust(m,value,why):
	var s=m.s
	s.trust=clampi(s.trust+value,0,100)
	if not s.get("alpha",false): return
	if s.last_trust!=s.trust:
		s.trust_curve.append([s.time,s.trust,why])
		s.last_trust=s.trust
		m.ops.log_event(m,"O5 • "+why+" • %d"%s.trust)

static func summary(m):
	var s=m.s
	var committed=0
	for order in s.projects.values(): committed+=order.price
	var rows=["Остаток $%.2f • завтра $%.2f"%[s.cash,s.cash+m.income-m.expense],"Долг $%.2f • в т.ч. зарплаты $%.2f"%[maxf(0,-s.cash),s.arrears],"Оплаченные стройки $%d"%committed]
	if s.cash<0: rows.append("Сократите расходы • запросите помощь")
	for item in s.ledger.slice(-14): rows.append("%d с   %+.2f   %s %s"%[item[0],item[2],item[1],item[3]])
	return "\n".join(rows)
