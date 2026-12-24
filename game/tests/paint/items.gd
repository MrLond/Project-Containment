extends "res://tests/paint/pixel.gd"

func stamp(id):
	start(24,20)
	match id:
		"500":
			case_at(7,8,10,12,"9a4a33")
			b(8,9,8,9,"7c3220")
			b(7,7,10,3,"eadfbc")
			b(9,10,1,8,"ffc176")
			for i in 6:
				b(10+i%2*3,11+int(i/2.0)*3,2,2,"ff4a39")
		"018":
			oval(12,13,6,6,"5c181d")
			oval(12,12,5,5,"c02522")
			oval(11,11,4,4,"f64029")
			b(9,9,3,2,"ffcd9b")
		"871":
			oval(12,17,10,2,"81432c")
			b(2,10,21,7,"be743d")
			b(2,13,21,2,"f0d9a8")
			oval(12,10,10,3,"f6e5bb")
			for i in 5:
				oval(4+i*4,9+i%2,1,2,"b92e2b")
				b(4+i*4,11,1,2,"ebc3a0")
			oval(12,6,3,2,"a72527")
			l(12,5,14,2,"527344")
		"012":
			case_at(5,2,14,18,PAPER)
			for i in 10:
				b(7,5+i,1+i%4,2,RED)
			l(14,7,11,16,"752b23")
		"914":
			case_at(3,4,18,16,BRASS)
			oval(12,11,6,6,DARK)
			mark(7,9,"914",PAPER)
	return img
