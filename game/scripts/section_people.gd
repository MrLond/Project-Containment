extends RefCounted
const COATS={"isd":"424050","raisa":"756763","science":"e3e9e9","engineer":"c68b3d","doctor":"60b7b1","guard":"364a5b","rapid":"283744","raid":"6b7149","d":"d57532","keeper":"84978d","service":"7394aa","admin":"484757","mtf":"282f31"}
var frames={}

func pose(a,p,t,path):
	var walking=path.gait_speed>0.08 and path.rest==0
	var act=1 if walking else p.act
	if p.mode in [40,41]: act=110
	if p.hit>t: act=122
	var frame=int(path.gait*12)%12 if walking else int(t*5+a.id)%6
	var key=[a.role,a.id%4,act,frame,p.running,p.limp,path.held]
	if not frames.has(key):
		frames[key]=paint(a.role,a.id%4,act,frame,p.running,p.limp,path.held)
	return frames[key]

func paint(role,n,act,frame,run,limp,held):
	var color=COATS.get(role,"546477")
	var skin=["be805b","ebbc93","945d46","dfac83"][n]
	var hair=["352b27","573d2e","252629","917354"][n]
	var armed=role in ["guard","rapid","mtf","raid"]
	var walk=act==1
	var lean=7 if walk and run else 4 if act in [68,98,122] else 0
	var sit=act in [62,80,92]
	var u=sin(frame*TAU/(12 if walk else 6))
	var shift=absi(roundi(u*3)) if walk else int(u)
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="96" height="168" viewBox="0 0 96 168"><g stroke-linejoin="round" stroke-linecap="round">'
	var pants="a54a26" if role=="d" else "284551" if role=="doctor" else "283343"
	for i in [-1,1]:
		var dx=i*(u*(31 if run else 23) if walk else 6)
		var dy=0
		if walk: dy=int(maxf(0,i*cos(frame*TAU/12))*(26 if run else 14))
		if limp and i==1: dy=2
		var knee=45+int(dx/2.0)+int(dy*0.6)
		if sit:
			knee=71+i*4
			dx=26+i*6
		var leg="M45 %d L%d %d L%d %d"%[91+shift,knee,124-dy/2.0,45+dx,156-dy]
		svg+='<path d="%s" fill="none" stroke="#16202b" stroke-width="17"/><path d="%s" fill="none" stroke="#%s" stroke-width="13"/><path d="M%d %d l10 1" stroke="#121a20" stroke-width="10"/>'%[leg,leg,pants,45+dx,159-dy]
	svg+='<g transform="translate(0 %d) skewX(%d) translate(%d 0)">'%[shift, -lean,lean]
	svg+='<path d="M30 49 Q44 35 60 48 L65 96 L26 96Z" fill="#%s" stroke="#202b32" stroke-width="3"/>'%color
	svg+='<path d="M47 48 L57 69 L55 46" fill="#485869"/><path d="M55 63h8v10h-8Z" fill="#edead6"/><path d="M28 86H63" stroke="#29313a" stroke-width="6"/>'
	svg+='<path d="M35 17 Q42 2 59 15 L61 26 L65 31 L60 32 L57 40 L50 40 L49 48 L39 42Z" fill="#%s" stroke="#282934" stroke-width="2"/>'%skin
	svg+='<path d="M59 19 L45 22 L44 31 L37 29 L35 36 Q22 %d 39 10 Q57 4 61 17Z" fill="#%s"/><circle cx="56" cy="26" r="2" fill="#241c1e"/>'%[13+n*5,hair]
	if n==1: svg+='<circle cx="30" cy="20" r="9" fill="#%s"/>'%hair
	if armed or role=="engineer":
		svg+='<path d="M29 22 Q31 0 48 5 Q62 5 64 19 L72 22Z" fill="#%s" stroke="#23313a" stroke-width="2"/>'%("f9bf49" if role=="engineer" else "1a232b")
	if armed:
		svg+='<path d="M25 49h25v34H25Z" fill="#202830"/><path d="M28 60h19m-19 7h19" stroke="#5c696a" stroke-width="4"/>'
		svg+='<path d="M35 60 L90 %d" stroke="#161a20" stroke-width="8"/>'%(56 if act==110 else 83)
	var hand=72 if held else 41-int(u*22) if walk else 75 if act or armed else 48
	var y=68 if held else 88-absf(u)*7 if walk else 58 if act==110 else 76+u*7 if act else 91+u
	svg+='<path d="M36 53 L%d %d L%d %d" fill="none" stroke="#192633" stroke-width="17"/><path d="M36 53 L%d %d L%d %d" fill="none" stroke="#%s" stroke-width="13"/><circle cx="%d" cy="%d" r="6" fill="#%s"/>'%[32+(hand-40)*0.24,y-9,hand,y,32+(hand-40)*0.24,y-9,hand,y,color,hand+3,y,skin]
	if held: svg+='<rect x="58" y="46" width="32" height="21" rx="3" fill="#795949" stroke="#293137" stroke-width="2"/><path d="M66 46v20m15-20v20" stroke="#cfc6ac" stroke-width="3"/>'
	if role=="doctor": svg+='<path d="M35 55v12m-6-6h12" stroke="#fff" stroke-width="4"/>'
	if act==80: svg+='<path d="M53 80h35l-5 6H58Z" fill="#b3babc"/><path d="M62 79h13" stroke="#be7840" stroke-width="4"/>'
	if act==98: svg+='<rect x="60" y="69" width="26" height="19" rx="3" fill="#973f31"/><path d="M73 72v12m-6-6h12" stroke="#fff" stroke-width="4"/>'
	if act==74: svg+='<path d="M61 78l4-25 19 4-4 25Z" fill="#ecdfbf"/><path d="M67 61l12 2m-13 2l12 2" stroke="#565653" stroke-width="1.5"/>'
	if act==68: svg+='<path d="M75 %d l10 -18" stroke="#52575a" stroke-width="6"/>'%y
	if limp or act==122: svg+='<path d="M27 55l13 4" stroke="#9e4031" stroke-width="7"/>'
	var img=Image.new()
	assert(not svg.is_empty())
	img.load_svg_from_string(svg+"</g></g></svg>")
	return ImageTexture.create_from_image(img)
