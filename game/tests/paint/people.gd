extends "res://tests/paint/pixel.gd"

const UNIFORM={
	"guard":["36434a","62727a","232a2d"],
	"mtf":["494e43","777c63","242925"],
	"raid":["706543","9b9058","373830"],
	"science":["c9d0c8","f1f0dd","858f91"],
	"d":["cd5821","ed8434","863c23"],
	"doctor":["599998","a2d4cb","38595c"],
	"tech":["495455","788585","293638"]
}

func body(role,v,n,sub=0):
	start(26,26)
	var cloth=UNIFORM[role]
	var suit=cloth[0]
	var edge=cloth[1]
	var shade=cloth[2]
	var skin=["d19870","a06b49","dfb38b"][v]
	var hair=["4e372d","292627","91806a"][v]
	var armed=role in ["guard","mtf","raid"]
	var walking=n>=8 and n<24
	var run=n>=16 and n<24
	var working=n>=24 and n<40
	var aim=n>=40
	var beat=n%8
	var lean=2 if run or working else 1 if aim else 0
	var bob=0
	if walking:
		bob=[0,1,0,-1,0,1,0,-1][beat] if run else [0,1,0,0,0,1,0,0][beat]
	elif n<8:
		bob=[0,0,0,1,1,1,0,0][beat]
	elif working:
		bob=[0,0,1,1,1,0,0,0][beat]
	elif n==41:
		bob=1
	var x=11+lean
	var y=2+bob
	var ankle=[-1,1]
	var lift=[0,0]
	if walking:
		for i in 2:
			var step=(beat+4*i)%8
			# Stance travels backwards by one eighth of a full stride per pose.
			var reach=[-8,-4,0,4,8,4,0,-4] if run else [-6,-3,0,3,6,3,0,-3]
			var height=[2,5,4,3,1,0,0,0] if run else [0,3,4,2,0,0,0,0]
			ankle[i]=roundi(lerpf(reach[step],reach[(step+1)%8],sub/3.0))
			lift[i]=roundi(lerpf(height[step],height[(step+1)%8],sub/3.0))
	for i in 2:
		var hip=9+i*3
		var knee=hip+roundi(ankle[i]*0.48)+lift[i]+lean
		var boot=hip+ankle[i]
		var dy=lift[i]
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
		if n==40:
			gy-=1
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
			hand+=roundi(ankle[1]*0.7)
			height-=int(abs(ankle[1])/2.0)
		if working:
			hand=[16,18,20,21,21,19,18,16][beat]
			height=[15,13,12,13,14,14,13,15][beat] if n<32 else [15,14,12,10,9,10,12,14][beat]
			if role=="science":
				b(17,14,7,2,DARK)
				if n>=32:
					b(hand,height-5,2,7,"b9d1c5")
					b(hand,height-1,2,3,"a9532d")
			if role=="tech":
				l(hand,height,hand+3,height-5,EDGE)
				b(hand+2,height-6,4,2,EDGE)
		for j in 3:
			l(ax+j,10+bob,ax+j,14+bob,suit)
			l(ax+j,14+bob,hand+j,height,edge if j==0 else suit)
		b(hand+1,height,2,2,skin)
		if role=="tech":
			case_at(5,16,8,5,"994735")
	if role=="doctor":
		b(x-4,y,9,3,PAPER)
		b(x,y,1,3,RED)
		b(x-1,y+1,3,1,RED)
		case_at(5,15,8,6,PAPER)
		b(8,16,2,4,RED)
		b(7,17,4,2,RED)
	if n==5 and not armed:
		p(x+2,y+3,skin)
	return img

func bake():
	var result=Image.create_empty(26*74,26*21,false,Image.FORMAT_RGBA8)
	var i=0
	for role in UNIFORM:
		for v in 3:
			var column=0
			for n in 42:
				for sub in (3 if n>=8 and n<24 else 1):
					result.blit_rect(body(role,v,n,sub),Rect2i(0,0,26,26),Vector2i(column*26,i*26))
					column+=1
			i+=1
	assert(result.save_png("res://assets/people.png")==OK)
