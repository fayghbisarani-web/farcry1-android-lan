extends RefCounted
## Original stylized equipment and character construction. No imported assets.
static func material(color: Color, metallic:=0.0) -> StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=0.82
	m.metallic=metallic
	return m

static func mesh(parent: Node3D, shape: PrimitiveMesh, pos: Vector3, m: Material, rot:=Vector3.ZERO) -> MeshInstance3D:
	var instance=MeshInstance3D.new()
	instance.mesh=shape
	instance.material_override=m
	instance.position=pos
	instance.rotation_degrees=rot
	parent.add_child(instance)
	return instance

static func box(parent: Node3D, pos: Vector3, size: Vector3, m: Material, rot:=Vector3.ZERO) -> MeshInstance3D:
	var b=BoxMesh.new()
	b.size=size
	return mesh(parent,b,pos,m,rot)

static func ball(parent: Node3D, pos: Vector3, radius: float, height: float, m: Material, scale_by:=Vector3.ONE) -> MeshInstance3D:
	var sphere=SphereMesh.new()
	sphere.radius=radius
	sphere.height=height
	sphere.radial_segments=10
	sphere.rings=5
	var instance=mesh(parent,sphere,pos,m)
	instance.scale=scale_by
	return instance

static func tube(parent: Node3D, pos: Vector3, radius: float, length: float, m: Material, rot:=Vector3.ZERO) -> MeshInstance3D:
	var c=CylinderMesh.new()
	c.top_radius=radius
	c.bottom_radius=radius
	c.height=length
	c.radial_segments=8
	return mesh(parent,c,pos,m,rot)

const Model=preload("res://scripts/equipment.gd")
const TEAM_COLORS=["#32cfca","#ffb14d","#b79bff","#fd6a4d","#d3ed71","#5eb4fc","#de8451","#82d294"]
static var outfits={}

static func outfit(team: int) -> ArrayMesh:
	if outfits.has(team): return outfits[team]
	var m=Model.new()
	var uniform=Color("#545d47") if team!=3 else Color("#645446")
	var accent=Color(TEAM_COLORS[posmod(team,TEAM_COLORS.size())])
	var webbing=Color("#80765b")
	var armor=Color("#27373b")
	var dark=Model.INK
	# All dimensions are local to the upper body pivot at chest height.
	m.oval(Vector3(0,-0.05,0),Vector3(0.48,0.65,0.34),uniform)
	m.slab(Vector3(0,0.012,0),Vector3(0.46,0.411,0.352),armor,Vector3.ZERO,0.57)
	m.slab(Vector3(0,-0.025,0.187),Vector3(0.35,0.373,0.152),uniform,Vector3.ZERO,0.47)
	m.slab(Vector3(0,0.058,0.266),Vector3(0.26,0.053,0.012),accent)
	m.slab(Vector3(0,0.117,-0.178),Vector3(0.27,0.055,0.018),accent)
	m.slab(Vector3(0,-0.235,0),Vector3(0.438,0.074,0.321),dark)
	for x in [-0.119,0,0.119]:
		m.slab(Vector3(x,-0.068,-0.186),Vector3(0.103,0.171,0.079),webbing)
		m.slab(Vector3(x,-0.017,-0.222),Vector3(0.105,0.058,0.024),uniform)
		m.slab(Vector3(x,-0.04,-0.235),Vector3(0.025,0.032,0.014),dark)
	# Collar, face wrap, visor and helmet with side guards.
	m.cylinder(Vector3(0,0.235,0),0.135,0.132,uniform,Vector3.ZERO)
	m.oval(Vector3(0,0.404,-0.02),Vector3(0.291,0.352,0.302),dark)
	m.slab(Vector3(0,0.376,-0.11),Vector3(0.232,0.177,0.168),armor,Vector3.ZERO,0.62)
	m.oval(Vector3(0,0.515,-0.018),Vector3(0.373,0.256,0.399),uniform)
	m.slab(Vector3(0,0.512,-0.11),Vector3(0.36,0.042,0.262),dark)
	m.slab(Vector3(0,0.575,-0.17),Vector3(0.072,0.08,0.036),armor)
	m.slab(Vector3(0,0.451,-0.166),Vector3(0.302,0.091,0.077),dark,Vector3.ZERO,0.65)
	for s in [-1,1]:
		m.slab(Vector3(s*0.069,0.452,-0.206),Vector3(0.124,0.061,0.012),accent,Vector3(0,s*-7,0),0.55)
		m.slab(Vector3(s*0.069,0.469,-0.216),Vector3(0.107,0.009,0.008),Color("#c1e7df"))
		m.oval(Vector3(s*0.155,0.43,-0.01),Vector3(0.081,0.16,0.135),armor)
		m.slab(Vector3(s*0.16,0.123,-0.142),Vector3(0.062,0.234,0.1),webbing,Vector3(0,0,s*-7))
		var shoulder=Vector3(s*0.262,0.127,-0.03)
		m.oval(shoulder,Vector3(0.207,0.255,0.255),uniform)
		m.cylinder(shoulder+Vector3(0,-0.054,-0.025),0.107,0.074,accent,Vector3(25,0,0))
		var elbow=Vector3(s*0.313,-0.1,-0.184)
		var wrist=Vector3(0.124,0.038,-0.34) if s>0 else Vector3(0.058,0.07,-0.629)
		m.oval((shoulder+elbow)/2,Vector3(0.172,0.361,0.172),uniform,Vector3(34,0,s*12))
		m.oval(elbow,Vector3(0.171,0.161,0.177),dark)
		var rot=Basis.looking_at(wrist-elbow).get_euler()*180/PI
		m.oval((wrist+elbow)*0.5,Vector3(0.151,0.144,wrist.distance_to(elbow)+0.097),uniform,rot)
		m.slab(wrist.lerp(elbow,0.24),Vector3(0.145,0.13,0.058),armor,rot,0.53)
		m.oval(wrist,Vector3(0.132,0.137,0.146),dark)
	outfits[team]=m.finish()
	return outfits[team]

static func leg(side: int) -> ArrayMesh:
	var key=side+12
	if outfits.has(key): return outfits[key]
	var m=Model.new()
	m.oval(Vector3(0,-0.164,0),Vector3(0.207,0.454,0.228),Model.OLIVE)
	m.slab(Vector3(0.073*side,-0.145,0),Vector3(0.114,0.171,0.172),Model.GLOVE)
	m.cylinder(Vector3(0,-0.498,0.012),0.083,0.361,Model.OLIVE,Vector3(-6,0,0),1.16)
	m.oval(Vector3(0,-0.369,-0.066),Vector3(0.176,0.183,0.123),Model.BODY)
	m.slab(Vector3(0,-0.641,0.014),Vector3(0.172,0.205,0.187),Model.RUBBER)
	m.slab(Vector3(0,-0.739,-0.042),Vector3(0.182,0.118,0.302),Model.INK,Vector3.ZERO,0.51)
	outfits[key]=m.finish()
	return outfits[key]

static func character(team: int) -> Node3D:
	var model=Node3D.new()
	var upper=MeshInstance3D.new()
	upper.name="Upper"
	upper.mesh=outfit(team)
	upper.position.y=1.15
	model.add_child(upper)
	for s in [-1,1]:
		var hip=MeshInstance3D.new()
		hip.name="Left" if s<0 else "Right"
		hip.mesh=leg(s)
		hip.position=Vector3(s*0.122,0.8,0)
		model.add_child(hip)
	return model
