extends RefCounted
# One static vertex-coloured mesh per bay. Coordinates are metres from the floor.
const STEEL="394552"
const TRIM="202931"
const WHITE="d6e2df"
const HAZARD="dc9b42"
const COLORS={"clinic":"7abbb6","lab":"6e9ebb","shop":"c58a48","post":"687c9a","safe":"719b79","euclid":"c5a348","keter":"ad4d40","generator":"d8a94a","gate":"be704c","control":"567e97"}
var mesh=SurfaceTool.new()
var parent
var cube=BoxMesh.new().get_mesh_arrays()
var tube=CylinderMesh.new()
var mat=StandardMaterial3D.new()

func _init():
	mat.vertex_color_use_as_albedo=true
	mat.roughness=0.83
	tube.radial_segments=12
	tube.rings=0
	tube.height=1

func part(x,y,z,w,h,d,col,axis=-1,angle=0.0):
	var a=cube if axis==-1 else tube.get_mesh_arrays()
	var basis=Basis(Vector3.FORWARD if axis!=2 else Vector3.RIGHT,angle)
	var color=Color(col)
	for i in a[Mesh.ARRAY_INDEX]:
		mesh.set_color(color)
		mesh.set_normal(basis*a[Mesh.ARRAY_NORMAL][i])
		mesh.add_vertex(Vector3(x,y,z)+basis*(a[Mesh.ARRAY_VERTEX][i]*Vector3(w,h,d)))

func label_at(x,y,z,txt,col,scale):
	var l=Label3D.new()
	l.text=txt
	l.font_size=64
	l.pixel_size=scale/64.0
	l.modulate=Color(col)
	l.outline_size=0
	l.position=Vector3(x,y,z)
	parent.add_child(l)

func terminal(x,y,z):
	part(x,y-0.32,z,0.12,0.5,0.12,STEEL)
	part(x,y,z,1.04,0.68,0.15,TRIM)
	part(x,y,z+0.08,0.93,0.54,0.02,"254652")
	for i in 5:
		part(x-0.25,y+0.17-i*0.08,z+0.1,0.27+i%3*0.07,0.028,0.01,"9cd8c8")
	for i in 4:
		part(x+0.12+i*0.08,y-0.07,z+0.1,0.05,0.1+i%3*0.08,0.01,"8db8ca")

func fan():
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		part(0,0,0,0.105,1.56,0.054,"839798",0,i*PI/6)
	var rotor=mesh.commit()
	mesh.clear()
	return rotor

func bay(node,r,stairs_up):
	parent=node
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k=r.kind
	var accent=COLORS.get(k,"78888a")
	var h=4.4*r.get("height",1)
	part(0,-0.3,-1.8,8,0.58,6.2,"303841")
	part(0,0,-1.8,7.94,0.06,6.15,"67737a")
	part(0,-0.16,1.31,8,0.07,0.04,"828787")
	part(0,h-0.67,-1.85,8,0.16,6.15,STEEL)
	for x in 8:
		part(x-3.5,(h-0.8)*0.5,-4.85,0.988,h-0.8,0.3,["7d898e","939d9d","899599"][(x+r.id)%3])
		part(x-3.5,0.04,0.99,0.8,0.01,0.07,HAZARD)
	part(0,1,-4.65,8,2,0.15,"555e64")
	part(0,2.08,-4.65,8,0.17,0.16,accent)
	for x in [-3.85,3.85]:
		part(x,1.8,-2.84,0.27,3.75,3.85,STEEL)
		part(x,1.8,-0.83,0.35,3.8,0.18,TRIM)
		part(x,1.7,-0.7,0.14,3.25,0.12,"777d78")
		part(x,1.6,-0.61,0.16,0.4,0.05,accent)
		for y in 4:
			part(x,0.3+y*0.16,-0.61,0.16,0.08,0.04,HAZARD)
	for i in 3:
		part(0,h-0.95,-1.2-i*0.31,0.22,8,0.22,[STEEL,accent,"818582"][i],1,PI/2)
	for x in [-3,-1,1,3]:
		part(x,h-0.95,-1.5,0.1,0.36,1,TRIM)
	part(0,h-1.07,-0.77,7.6,0.32,0.21,"27323a")
	part(0,h-1.23,-0.65,7.6,0.045,0.05,accent)
	label_at(-2.05,h-1.06,-0.64,"%03d   /   %s"%[r.id,"CELL" if k=="safe" else k.to_upper()],WHITE,0.235)
	for i in 12:
		part(2+i*0.13,h-1.07,-0.64,0.07,0.18,0.03,"4f5759")
	part(0,h-0.87,-2.9,3,0.15,0.42,"efffff")
	if k=="stairs":
		if not stairs_up:
			part(0,0.45,-2.6,6.7,0.06,0.06,HAZARD)
			for i in 7: part(i-3,0.23,-2.6,0.046,0.46,0.047,STEEL)
		for i in (19 if stairs_up else 0):
			part(-3.22+i*0.355,i*0.235,-1.8,0.38,0.12,1.8,"9a9e9a")
			if i%3==0: part(-3.22+i*0.355,i*0.235+0.4,-0.9,0.05,0.8,0.06,HAZARD)
		if stairs_up: part(0,2.93,-0.9,7.85,0.074,0.08,HAZARD,0,-0.585)
	elif k=="lift":
		for x in [-1.7,1.7]:
			part(x,1.8,-1.4,0.25,4.4,1.5,"a2afb5")
			part(x,1.8,-0.6,0.08,4.4,0.14,HAZARD)
	else:
		part(-2.62,1.29,-1.51,1.84,2.58,0.42,TRIM)
		part(-2.62,1.2,-1.27,1.54,2.4,0.08,"121922")
		part(-1.56,1.41,-1.09,0.22,0.34,0.2,STEEL)
		part(-1.56,1.48,-0.98,0.13,0.08,0.03,"a7e9c4")
		fit(k,accent,r)
	var display=MeshInstance3D.new()
	display.mesh=mesh.commit()
	display.material_override=mat
	node.add_child(display)
	mesh.clear()

func fit(k,c,r):
	if preload("res://scripts/section_fittings.gd").furnish(self,k,r): return
	if k in ["generator","backup"]:
		for x in [0.0,2.17]:
			part(x,1.18,-3,2,2.35,1.7,"4f625e")
			part(x,1.27,-2.1,1.8,0.32,1.8,TRIM,2,PI/2)

			part(x,1.27,-1.8,0.46,0.15,0.46,c,2,PI/2)
			part(x,2.77,-3,0.56,0.96,0.56,STEEL,1)
			part(x,0.23,-2.12,2,0.16,0.23,c)
	elif k in ["clinic","ward","quarantine","dorm","block","barracks"]:
		for x in [-0.28,2.06]:
			for y in ([0.68,1.98] if k in ["block","dorm","barracks"] else [0.68]):
				part(x,y,-2.34,2.16,0.22,1,WHITE)
				part(x+0.28,y+0.12,-2.34,1.6,0.14,1.02,c)
				part(x-0.74,y+0.16,-2.34,0.49,0.18,0.81,"f9ffff")
				for dx in [-1,1]:
					part(x+dx,y*0.5,-2.1,0.095,y+0.65,0.6,STEEL)
		if k=="clinic":
			terminal(2.45,1.95,-3.8)
			part(0,2,-4,0.33,1.13,0.1,WHITE)
			part(0,2,-4,1.13,0.33,0.1,WHITE)
	elif k in ["safe","euclid","keter","vault"]:
		for x in [-0.85,2.92]:
			part(x,1.44,-2.8,0.32,2.88,2.86,STEEL)
		for y in [0.23,2.59]:
			part(1,y,-2.8,4,0.44,2.86,c)
		part(1,1.45,-4.05,3.7,2,0.25,"263639")
		part(1,0.78,-2.6,1.4,0.68,1.15,"899493")
		part(1,1.13,-2.6,1.53,0.05,1.3,TRIM)
		if r.scp:
			label_at(1,2,-3.8,"SCP   /   "+r.scp,WHITE,0.34)
			preload("res://scripts/section_fittings.gd").specimen(self,r.scp)
	elif k not in ["hall","gate"]:
		part(1.1,0.94,-2.34,4.64,0.11,1.2,WHITE)
		for x in [-0.68,2.86]:
			part(x,0.47,-2.34,0.93,0.94,1.12,c)
			for i in 3:
				part(x,0.18+i*0.28,-1.75,0.67,0.05,0.06,STEEL)
		terminal(0.1,1.58,-2.42)
		if k in ["lab","testlab"]:
			for i in 5:
				part(2+i*0.25,1.29,-2.31,0.17,0.6,0.17,["90c5bd","d8aa76"][i%2],1)
				part(2+i*0.25,1.59,-2.31,0.18,0.08,0.18,WHITE,1)
			part(1.22,1.4,-2.5,0.14,0.85,0.22,TRIM,0,-0.41)
			part(1.35,1.76,-2.5,0.48,0.22,0.22,WHITE)
		else:
			terminal(2.4,1.58,-2.53)
