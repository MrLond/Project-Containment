extends RefCounted

static func furnish(a,k,r):
	if k in ["post","armory","checkpoint","isd"]:
		for x in [-0.48,0.64,1.76]:
			a.part(x,1.14,-3.46,1.06,2.24,0.8,"35474b")
			a.part(x,1.17,-2.99,0.92,1.94,0.14,"506367")
			for i in 4:
				a.part(x,1.95-i*0.095,-2.91,0.6,0.046,0.04,a.TRIM)
			a.part(x+0.29,1.08,-2.86,0.06,0.36,0.06,"b6bbab")
			a.part(x,1.48,-2.88,0.34,0.14,0.05,a.HAZARD)
		a.terminal(2.94,1.42,-3.32)
	elif k in ["warehouse","archive","janitor","server"]:
		for x in [-0.54,1.02,2.58]:
			for dx in [-0.7,0.7]:
				a.part(x+dx,1.34,-3.16,0.12,2.68,1.16,a.STEEL)
			for i in 4:
				var y=0.1+i*0.63
				a.part(x,y,-3.16,1.51,0.09,1.16,a.TRIM)
				a.part(x,y+0.29,-3.14,1.22,0.49,0.98,"353b41" if k=="server" else "877559")
				a.part(x,y+0.31,-2.6,0.34,0.1,0.02,"7cbd99" if k=="server" else a.WHITE)
	elif k in ["canteen","lounge"]:
		a.part(0.94,1.2,-4.45,4.75,2.32,0.32,"515f5e")
		for i in 6:
			a.part(-0.88+i*0.74,2.07,-4.13,0.68,0.8,0.4,"b5b4a1")
			a.part(-0.67+i*0.74,1.86,-3.88,0.15,0.034,0.09,a.TRIM)
		for x in [-0.1,2.22]:
			a.part(x,0.49,-2.74,0.16,0.94,0.46,a.STEEL)
			a.part(x,0.96,-2.74,1.6,0.09,0.91,"ae8e6e")
			a.part(x,1.04,-2.75,0.62,0.046,0.5,a.WHITE)
			for dx in [-0.86,0.86]:
				a.part(x+dx,0.58,-2.5,0.53,0.09,0.52,"677980")
				a.part(x+dx,0.28,-2.5,0.12,0.57,0.25,a.STEEL)
				a.part(x+dx*1.23,0.89,-2.5,0.085,0.68,0.45,"677980")
	elif k in ["shop","engineering","vent"]:
		a.part(0.95,1.86,-3.48,4.72,1.48,0.23,"39484d")
		for i in 12:
			var x=-1.05+i*0.36
			var h=0.38+0.14*((i+r.id)%4)
			a.part(x,2.16-h*0.5,-3.28,0.07,h,0.08,"a4b7b9")
			a.part(x,2.22,-3.28,0.18,0.18,0.12,a.HAZARD if i%2 else a.WHITE)
		a.part(0.92,0.92,-2.84,4.7,0.14,1.65,"a48769")
		for x in [-0.8,2.61]:
			a.part(x,0.43,-2.84,1.2,0.86,1.35,a.STEEL)
			for y in 3: a.part(x,0.2+y*0.24,-2.14,0.87,0.07,0.12,"7f989e")
		a.part(2.34,1.11,-2.29,0.68,0.24,0.4,"973e2f")
		a.part(2.34,1.31,-2.29,0.28,0.16,0.06,a.TRIM)
	elif k in ["entry","gate","hall"]:
		for x in [0,2]:
			a.part(x,1.31,-3.96,1.91,2.62,0.29,a.STEEL)
			a.part(x,1.36,-3.79,1.76,2.39,0.06,"6b797b")
			a.part(x,1.88,-3.72,1.36,0.44,0.12,"26383f")
			for i in 6:
				a.part(x-0.65+i*0.25,0.28,-3.71,0.11,0.25,0.04,a.HAZARD,0,0.45)
		a.label_at(0.94,2.88,-3.62,"SITE  /  07" if k=="entry" else "ACCESS   "+str(r.id),a.WHITE,0.26)
	else: return false
	return true

static func specimen(a,id):
	match id:
		"500":
			a.part(1,1.33,-2.5,0.37,0.36,0.37,"e1c6ac",1)
			a.part(1,1.49,-2.5,0.4,0.08,0.4,"8f5040",1)
		"914":
			a.part(1,1.45,-2.5,2.76,1.38,1.13,"886c4c")
			for x in [0,2]:
				a.part(x,1.43,-1.89,0.71,1.15,0.13,"3b4141")
				a.part(x,1.43,-1.79,0.06,0.43,0.06,a.HAZARD)
			a.part(1,1.66,-1.84,0.74,0.14,0.74,a.TRIM,2,PI/2)
			a.part(1,1.72,-1.71,0.08,0.48,0.1,a.HAZARD,0,0.47)
		"012":
			a.part(1,1.53,-2.5,1.19,0.89,0.26,"4b3935")
			a.part(1,1.53,-2.32,0.98,0.68,0.11,"dacba6")
			for y in 6: a.part(1,1.33+0.077*y,-2.25,0.72,0.02,0.01,"874c43")
		"018":
			for i in 9:
				var y=(i-4)*0.05
				var d=sqrt(0.22*0.22-y*y)*2
				a.part(1,1.38+y,-2.6,d,0.05,d,"b44c3d",1)
		"871":
			for i in 4: a.part(1,1.225+0.11*i,-2.64,0.84,0.11,0.84,"ecd7b5" if i%2 else "795042",1)
