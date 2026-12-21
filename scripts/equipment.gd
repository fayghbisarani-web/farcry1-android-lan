extends RefCounted
## Low-poly field equipment. Bake each rigid part into a single vertex-colour mesh.
const A=preload("res://scripts/armory.gd")
const Profiles=preload("res://scripts/identities.gd")
const INK=Color("#151b23")
const RUBBER=Color("#242a2c")
const BODY=Color("#2b343f")
const EDGE=Color("#59616e")
const STEEL=Color("#97a6ad")
const BRASS=Color("#efa744")
const TAN=Color("#b18958")
const OLIVE=Color("#667350")
const BLUE=Color("#43d6dc")
const GLOVE=Color("#423f37")
static var cache={}
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()

func point(p: Vector3,n: Vector3,c: Color) -> void:
	vertices.append(p)
	normals.append(n)
	colors.append(c)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	var n=(b-a).cross(c-a).normalized()
	var start=vertices.size()
	for p in [a,b,c,d]: point(p,n,tint)
	for i in [0,2,1,0,3,2]: indices.append(start+i)

# Cross-section with bevelled edges, extruded along local Z.
func slab(p: Vector3,size: Vector3,tint: Color,rot:=Vector3.ZERO,bevel:=0.18) -> void:
	var r=Basis.from_euler(rot*PI/180)
	var x=size.x/2
	var y=size.y/2
	var k=minf(x,y)*bevel
	var corners=[Vector2(x-k,y),Vector2(-x+k,y),Vector2(-x,y-k),Vector2(-x,-y+k),
		Vector2(-x+k,-y),Vector2(x-k,-y),Vector2(x,-y+k),Vector2(x,y-k)]
	var near=[]
	var far=[]
	for v in corners:
		near.append(p+r*Vector3(v.x,v.y,size.z/2))
		far.append(p+r*Vector3(v.x,v.y,-size.z/2))
	for i in range(8):
		var j=(i+1)%8
		quad(near[i],far[i],far[j],near[j],tint)
	for i in range(1,7):
		var k0=vertices.size()
		for q in [near[0],near[i],near[i+1]]: point(q,r.z,tint)
		for q in [far[0],far[i+1],far[i]]: point(q,-r.z,tint)
		for j in [0,2,1,3,5,4]: indices.append(k0+j)

func primitive(m: PrimitiveMesh,p: Vector3,s: Vector3,c: Color,rot: Vector3) -> void:
	var data=m.get_mesh_arrays()
	var basis=Basis.from_euler(rot*PI/180).scaled_local(s)
	var normal_basis=basis.inverse().transposed()
	var offset=vertices.size()
	for i in range(data[Mesh.ARRAY_VERTEX].size()):
		point(p+basis*data[Mesh.ARRAY_VERTEX][i],(normal_basis*data[Mesh.ARRAY_NORMAL][i]).normalized(),c)
	for i in data[Mesh.ARRAY_INDEX]: indices.append(offset+i)

func cylinder(p: Vector3,r: float,len_z: float,c: Color,rot:=Vector3(90,0,0),taper:=1.0) -> void:
	var shape=CylinderMesh.new()
	shape.radial_segments=12
	shape.height=1
	shape.top_radius=taper
	shape.bottom_radius=1
	primitive(shape,p,Vector3(r,len_z,r),c,rot)

func oval(p: Vector3,diameters: Vector3,c: Color,rot:=Vector3.ZERO) -> void:
	var shape=SphereMesh.new()
	shape.radial_segments=10
	shape.rings=5
	primitive(shape,p,diameters,c,rot)

func finish() -> ArrayMesh:
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=0.56
	mat.metallic=0.085
	mesh.surface_set_material(0,mat)
	return mesh

static func part(index: int,component: String,outfit:=0,colors: int=-1) -> MeshInstance3D:
	var key=component+str(index)+"_"+str(outfit)+"_"+str(Profiles.look(outfit,colors)&7)
	if not cache.has(key):
		var b=new()
		match component:
			"Receiver":
				if index==A.PISTOL: b.pistol()
				else: b.long_arm(index)
			"Magazine": b.magazine(index)
			"Hands": b.hands(index,Profiles.cloth(outfit,colors))
		cache[key]=b.finish()
	var result=MeshInstance3D.new()
	result.name=component
	result.mesh=cache[key]
	return result

static func world_weapon(index: int) -> Node3D:
	var item=Node3D.new()
	item.add_child(part(index,"Receiver"))
	item.add_child(part(index,"Magazine"))
	return item

func pistol() -> void:
	slab(Vector3(0,-0.013,-0.053),Vector3(0.054,0.048,0.238),INK)
	slab(Vector3(0,0.024,-0.06),Vector3(0.057,0.058,0.244),STEEL,Vector3.ZERO,0.36)
	slab(Vector3(0,0.052,-0.06),Vector3(0.033,0.005,0.221),BODY)
	slab(Vector3(0,0.021,0.064),Vector3(0.046,0.042,0.009),BODY)
	cylinder(Vector3(0,0.021,-0.185),0.018,0.014,INK)
	slab(Vector3(0,-0.085,0.042),Vector3(0.052,0.133,0.077),RUBBER,Vector3(-14,0,0))
	slab(Vector3(0,-0.077,-0.021),Vector3(0.017,0.012,0.091),INK)
	slab(Vector3(0,-0.052,-0.064),Vector3(0.017,0.055,0.012),INK)
	slab(Vector3(0,0.054,-0.046),Vector3(0.041,0.007,0.06),RUBBER)
	slab(Vector3(0,0.058,-0.046),Vector3(0.029,0.003,0.042),EDGE)
	for s in [-1,1]:
		slab(Vector3(s*0.018,0.062,0.042),Vector3(0.014,0.019,0.022),INK)
		slab(Vector3(s*0.018,0.065,0.054),Vector3(0.007,0.006,0.003),BLUE)
		for i in range(7):
			slab(Vector3(s*0.028,0.022,0.045-i*0.009),Vector3(0.003,0.038,0.004),BODY,Vector3(14,0,0))
	slab(Vector3(0,0.061,-0.154),Vector3(0.011,0.018,0.016),INK)
	slab(Vector3(0,0.064,-0.145),Vector3(0.006,0.007,0.003),BRASS)

func long_arm(index: int) -> void:
	var heavy=index==A.LMG
	var scoped=index==A.SNIPER
	var skin=TAN if scoped else (OLIVE if heavy else BODY)
	var width=0.107 if heavy else 0.082
	slab(Vector3(0,0,-0.04),Vector3(width,0.117,0.35),skin,Vector3.ZERO,0.37)
	slab(Vector3(0,-0.041,0),Vector3(width+0.006,0.053,0.235),RUBBER)
	slab(Vector3(0,0.047,-0.036),Vector3(width*0.74,0.036,0.335),INK)
	slab(Vector3(0,-0.113,0.048),Vector3(0.052,0.142,0.069),RUBBER,Vector3(-17,0,0))
	# Cheek pad, butt and stock tube.
	cylinder(Vector3(0,0.005,0.243),0.032,0.23,INK)
	slab(Vector3(0,-0.01,0.274),Vector3(0.074,0.113,0.177),skin,Vector3(7,0,0),0.46)
	slab(Vector3(0,0.031,0.242),Vector3(0.078,0.046,0.175),RUBBER,Vector3.ZERO,0.56)
	slab(Vector3(0,-0.044,0.36),Vector3(0.081,0.17,0.039),INK)
	for i in range(14):
		slab(Vector3(0,0.069,0.105-i*0.023),Vector3(0.067,0.012,0.015),EDGE if i%4==0 else BODY)
	var length=0.75 if scoped else (0.66 if heavy else 0.565)
	cylinder(Vector3(0,0.015,-(length+0.19)*0.5),0.018 if scoped else 0.023,length-0.19,INK)
	cylinder(Vector3(0,0.015,-length),0.03,0.092,BODY)
	for i in range(3): cylinder(Vector3(0,0.015,-length-0.024+i*0.022),0.031,0.009,INK)
	slab(Vector3(0,0,-0.309),Vector3(0.082,0.095,0.228),skin if not heavy else INK,Vector3.ZERO,0.55)
	for i in range(8):
		slab(Vector3(0,0.048,-0.224-i*0.026),Vector3(0.065,0.012,0.017),RUBBER)
	for side in [-1,1]:
		for i in range(7):
			slab(Vector3(0.041*side,0.009,-0.235-i*0.026),Vector3(0.005,0.031,0.014),EDGE if heavy else INK,Vector3(18,0,0))
		# Receiver fasteners, inset side panel and a short serrated charge handle.
		slab(Vector3((width*0.5+0.002)*side,-0.025,-0.05),Vector3(0.006,0.019,0.124),BODY)
		for i in range(6):
			slab(Vector3((width*0.5+0.006)*side,-0.025,-0.092+i*0.017),Vector3(0.004,0.013,0.006),INK,Vector3(12,0,0))
		for z in [-0.154,0.072]:
			cylinder(Vector3((width*0.5+0.003)*side,-0.012,z),0.012,0.008,EDGE,Vector3(0,0,90))
			cylinder(Vector3((width*0.5+0.008)*side,-0.012,z),0.006,0.004,INK,Vector3(0,0,90))
		slab(Vector3(side*0.043,0.048,0.105),Vector3(0.037,0.018,0.023),INK)
		for j in range(3):
			slab(Vector3(side*(0.039+j*0.007),0.057,0.106),Vector3(0.003,0.005,0.022),EDGE)
		slab(Vector3(width*0.5*side,0.006,-0.035),Vector3(0.005,0.025,0.148),INK)
		slab(Vector3((width*0.5+0.004)*side,0.006,-0.033),Vector3(0.005,0.015,0.083),STEEL)
		for z in [-0.154,0.072]:
			cylinder(Vector3(width*0.5*side,-0.013,z),0.009,0.01,INK,Vector3(0,0,90))
		slab(Vector3(side*0.044,0,-0.184),Vector3(0.009,0.044,0.025),A.COLOR[index])
	if scoped:
		scope()
	elif heavy:
		# Box-fed belt and folding carry handle.
		for i in range(7):
			var angle=i*0.26
			var x=-0.058-0.067*sin(angle)
			var y=-0.046+0.066*cos(angle)
			cylinder(Vector3(x,y,-0.125),0.009,0.083,BRASS)
			cylinder(Vector3(x,y,-0.099),0.01,0.013,RUBBER)
		for z in [-0.19,-0.048]: slab(Vector3(0,0.102,z),Vector3(0.022,0.083,0.026),BODY)
		cylinder(Vector3(0,0.14,-0.119),0.019,0.169,RUBBER)
		cylinder(Vector3(0,0.014,-0.463),0.041,0.11,OLIVE)
	else:
		# Open reflex sight with a notched hood.
		slab(Vector3(0,0.085,0.005),Vector3(0.08,0.025,0.066),RUBBER)
		for s in [-1,1]:
			slab(Vector3(s*0.037,0.119,0.005),Vector3(0.008,0.066,0.032),INK,Vector3(0,0,s*7))
			slab(Vector3(s*0.023,0.088,0.04),Vector3(0.009,0.006,0.004),BLUE)
		slab(Vector3(0,0.151,0.005),Vector3(0.075,0.009,0.031),INK)
		for s in [-1,1]:
			slab(Vector3(s*0.031,0.144,0.009),Vector3(0.011,0.022,0.028),INK,Vector3(0,0,s*41))
			cylinder(Vector3(0.026*s,0.152,0.014),0.003,0.014,EDGE)
			slab(Vector3(0.04*s,0.118,0.018),Vector3(0.002,0.045,0.006),EDGE,Vector3(0,0,7*s))
		slab(Vector3(0,0.092,-0.4),Vector3(0.009,0.086,0.018),INK)
		slab(Vector3(0,0.129,-0.388),Vector3(0.008,0.01,0.006),BRASS)

func scope() -> void:
	for z in [-0.147,0.045]:
		slab(Vector3(0,0.089,z),Vector3(0.051,0.054,0.034),INK)
		cylinder(Vector3(0,0.128,z),0.048,0.033,BODY)
	cylinder(Vector3(0,0.128,-0.064),0.035,0.38,INK)
	cylinder(Vector3(0,0.128,-0.234),0.063,0.13,RUBBER,Vector3(90,0,0),0.59)
	cylinder(Vector3(0,0.128,-0.305),0.065,0.05,INK)
	cylinder(Vector3(0,0.128,0.111),0.057,0.10,RUBBER)
	for z in [0.075,0.088,0.10,0.144,0.16]:
		cylinder(Vector3(0,0.128,z),0.060,0.006,EDGE if z==0.144 else INK)
	cylinder(Vector3(0,0.128,0.164),0.046,0.005,Color("#093042"))
	cylinder(Vector3(0,0.128,0.167),0.036,0.003,Color("#15536a"))
	oval(Vector3(-0.013,0.144,0.17),Vector3(0.036,0.009,0.002),BLUE,Vector3(0,0,30))
	cylinder(Vector3(0,0.174,-0.036),0.028,0.048,BODY,Vector3.ZERO)
	cylinder(Vector3(-0.047,0.128,-0.036),0.025,0.045,BODY,Vector3(0,0,90))

func magazine(index: int) -> void:
	if index==A.PISTOL:
		slab(Vector3(0,-0.157,0.061),Vector3(0.062,0.024,0.085),INK)
	elif index==A.LMG:
		slab(Vector3(-0.046,-0.135,-0.128),Vector3(0.197,0.18,0.166),OLIVE)
		for y in [-0.06,-0.209]: slab(Vector3(-0.046,y,-0.128),Vector3(0.201,0.02,0.177),INK)
		slab(Vector3(-0.082,-0.124,-0.04),Vector3(0.05,0.03,0.014),BRASS)
	else:
		var h=0.115 if index==A.SNIPER else 0.20
		slab(Vector3(0,-h/2-0.045,-0.112),Vector3(0.062,h,0.092),RUBBER,Vector3(11,0,0))
		slab(Vector3(0,-h-0.04,-0.125),Vector3(0.067,0.021,0.096),BODY,Vector3(11,0,0))

func hands(index: int,sleeve: Color) -> void:
	var pistol_grip=index==A.PISTOL
	var palm=Vector3(0.01,-0.096,0.055)
	var front=Vector3(-0.037,-0.101,0.005) if pistol_grip else Vector3(-0.045,-0.05,-0.298)
	for s in [-1,1]:
		var grip=palm if s>0 else front
		var cuff=grip+Vector3(s*0.063,-0.055,0.084)
		var elbow=grip+Vector3(0.22 if s>0 else -0.189,-0.235,0.378)
		var axis=elbow-cuff
		var rot=Basis.looking_at(-axis.normalized(),Vector3.UP).get_euler()*180/PI
		oval((cuff+elbow)*0.5,Vector3(0.136,0.14,axis.length()+0.16),sleeve,rot)
		for j in range(3):
			var pos=cuff+axis*(0.03+j*0.097)
			slab(pos,Vector3(0.115+j*0.008,0.118+j*0.008,0.034),INK if j==0 else GLOVE,rot,0.58)
		oval(grip,Vector3(0.116,0.119,0.152),GLOVE)
		oval(grip+Vector3(s*0.035,0.007,0.032),Vector3(0.066,0.098,0.105),RUBBER)
		if s<0 and not pistol_grip:
			for i in range(4):
				oval(grip+Vector3(0.05,-0.015,0.043-0.03*i),Vector3(0.116,0.057,0.032),GLOVE)
			oval(grip+Vector3(-0.024,0.041,0.006),Vector3(0.049,0.061,0.14),RUBBER,Vector3(-14,0,0))
		else:
			for i in range(3):
				oval(grip+Vector3(-0.021,0.035-i*0.03,-0.033),Vector3(0.106,0.034,0.061),GLOVE)
