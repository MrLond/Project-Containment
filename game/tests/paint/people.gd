extends "res://tests/paint/pixel.gd"

const UNIFORM={
	"guard":["36434a","62727a","232a2d"],
	"mtf":["494e43","777c63","242925"],
	"raid":["706543","9b9058","373830"],
	"science":["c9d0c8","f1f0dd","858f91"],
	"d":["cd5821","ed8434","863c23"],
	"tech":["495455","788585","293638"]
}

func body(role,v,n):
	start(26,26)
	var cloth=UNIFORM[role]
	var suit=cloth[0]
	var edge=cloth[1]
	var shade=cloth[2]
	var skin=["d19870","a06b49","dfb38b"][v]
	var hair=["4e372d","292627","91806a"][v]
	var armed=role in ["guard","mtf","raid"]
	var walking=n>=2 and n<=9
	var run=n in [6,7,8,9]
	var working=n in [10,11,12,13]
	var aim=n>=14
	var lean=2 if run or working else 1 if aim else 0
	var bob=1 if (walking and n%2==1) or n==15 else 0
	var x=11+lean
	var y=2+bob
	var ankle=[-1,1]
	if walking:
		ankle=[[-4,4],[0,2],[4,-4],[-1,1]][n%4]
	for i in 2:
		var hip=9+i*3
		var knee=hip+maxi(0,ankle[i])+lean
		var boot=hip+ankle[i]*(1.4 if run else 1)
		var dy=3 if walking and ((n%4==1 and i==0) or (n%4==3 and i==1)) else 0
		var color=shade if not i else suit
		if role=="science":
			color=DARK if not i else "464953"
		for j in 4:
			l(hip+j-1,16+bob,knee+j-1,19+bob,INK if j==0 else color)
			l(knee+j-1,19+bob,boot+j-1,23-dy,INK if j==0 else color)
		b(boot-1,23-dy,5,2,"16191a")
		b(boot,23-dy,3,1,"353335")
		if armed:
			b(knee,19,3,2,shade)
	b(7+lean,9+bob,9,8,INK)
	b(8+lean,8+bob,7,8,suit)
	b(8,15+bob,7,2,shade)
	b(8+lean,9+bob,6,2,edge)
	b(x,7+bob,3,3,skin)
	b(x-3,y+1,7,6,INK)
	b(x-2,y,5,7,skin)
	b(x+2,y+2,2,4,skin)
	b(x+4,y+4,1,1,skin)
	p(x+2,y+3,"231d1b")
	p(x+2,y+5,"915834")
	b(x-3,y+1,3,4,hair)
	b(x-2,y,5,2,hair)
	b(x-1,y+4,1,2,skin)
	if armed or role=="tech":
		b(x-4,y+1,8,3,shade)
		b(x-3,y-1,6,4,suit)
		b(x-2,y-1,4,1,edge)
		b(x-4,y+2,9,1,INK)
		b(x-3,y+3,2,3,MID)
		if role=="raid":
			b(x-3,y+4,7,3,shade)
			b(x-4,y,8,2,"7e764c")
			b(x-6,y+2,3,2,shade)
		if role=="mtf":
			b(x-3,y+4,7,3,INK)
			b(x+1,y+5,2,1,MID)
			b(x+3,y,2,3,DARK)
			b(x-3,y,2,1,PAPER)
		if role=="tech":
			b(x-4,y+1,10,2,WARN)
			b(x-3,y-1,7,3,"edb947")
			b(x-2,y-1,4,1,PAPER)
			b(8+lean,12+bob,7,2,WARN)
	if armed:
		b(6+lean,9+bob,10,7,"222929")
		b(9+lean,10+bob,6,3,"47504c")
		for i in 3:
			b(8+lean+3*i,13+bob,2,3,MID)
		b(5+lean,10+bob,3,6,shade)
		b(5+lean,5+bob,1,7,INK)
		b(6+lean,11+bob,1,1,EDGE)
		b(6+lean,13+bob,5,2,"cbc4a8" if role=="guard" else "949465")
		b(6+lean,16+bob,3,3,INK)
		var gy=9+bob if aim else 12+bob
		b(12,gy,11,3,INK)
		b(19,gy+1,7,1,INK)
		b(14,gy-1,3,1,DARK)
		b(18,gy,4,1,MID)
		b(16,gy+2,2,4,DARK)
		b(19,gy+2,2,2,skin)
		b(13,gy+2,2,2,skin)
		l(10,11+bob,11,gy+3,suit)
		b(10,gy+2,4,2,edge)
	elif role=="science":
		b(x,9+bob,2,6,"65747b")
		b(x+1,10+bob,1,4,"874136")
		b(x+3,11+bob,2,3,"f6e1aa")
		p(x+3,12+bob,RED)
		b(7,14+bob,4,5,edge)
		b(12,14+bob,3,4,suit)
		if v==1:
			oval(x-4,y+3,2,3,hair)
		elif v==2:
			b(x,y+3,4,1,INK)
			p(x+2,y+3,"b9d1c9")
		else:
			b(x-1,y-1,3,1,hair)
		if not working:
			b(14,12+bob,5,6,"846339")
			b(14,11+bob,5,2,"d3b27e")
			b(14,11+bob,4,1,PAPER)
	elif role=="d":
		b(x+1,11+bob,4,2,PAPER)
		b(x+2,11+bob,2,1,INK)
		b(x-2,y+6,5,1,hair if v else skin)
		if v==1:
			b(x-2,y,5,2,skin)
	if not armed or working:
		var ax=8+lean
		var hand=13+lean if role=="science" else 10+lean
		var height=15+bob
		if walking:
			hand+=int(ankle[1])
			height-=int(abs(ankle[1])/2.0)
		if working:
			hand=19+(n%2)*2
			height=12 if n==10 else 14 if n==11 else 10+n%2*4
			if role=="science":
				b(17,14,7,2,DARK)
				if n>=12:
					b(hand,6,2,7,"b9d1c5")
					b(hand,10,2,3,"a9532d")
			if role=="tech":
				l(hand,height,hand+3,height-5,EDGE)
				b(hand+2,height-6,4,2,EDGE)
		for j in 3:
			l(ax+j,10+bob,ax+j,14+bob,suit)
			l(ax+j,14+bob,hand+j,height,edge if j==0 else suit)
		b(hand+1,height,2,2,skin)
		if role=="tech":
			case_at(5,16,8,5,"994735")
	if n==1 and not armed:
		p(x+2,y+3,skin)
	return img

func bake():
	var result=Image.create_empty(26*16,26*18,false,Image.FORMAT_RGBA8)
	var i=0
	for role in UNIFORM:
		for v in 3:
			for n in 16:
				result.blit_rect(body(role,v,n),Rect2i(0,0,26,26),Vector2i(n*26,i*26))
			i+=1
	assert(result.save_png("res://assets/people.png")==OK)
