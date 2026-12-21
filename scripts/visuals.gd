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
const Profiles=preload("res://scripts/identities.gd")
const TEAM_COLORS=["#32cfca","#ffb14d","#b79bff","#fd6a4d","#d3ed71","#5eb4fc","#de8451","#82d294"]
static var outfits={}

static var fabric: ShaderMaterial
static func baked(m, key: Vector3i) -> ArrayMesh:
	if not fabric:
		fabric=ShaderMaterial.new()
		fabric.shader=preload("res://textures/gear.gdshader")
		fabric.set_shader_parameter("fabric",preload("res://textures/grass.webp"))
	var surface=m.finish()
	surface.surface_set_material(0,fabric)
	if outfits.size()>56: outfits.clear()
	outfits[key]=surface
	return surface

static func outfit(team: int,id: int,style: int) -> ArrayMesh:
	var key=Vector3i(team,id,style)
	if outfits.has(key): return outfits[key]
	var m=Model.new()
	var guard=id==Profiles.GUARD
	var uniform=Color("#645446") if guard else Profiles.cloth(id,style)
	var headgear=Profiles.GUARD if guard else ((style>>3)&3)
	var dye=style>>5
	var hat=uniform if guard or dye<=0 else Profiles.DYES[dye]
	var accent=Color(TEAM_COLORS[posmod(team,TEAM_COLORS.size())])
	var webbing=Color("#80765b") if guard else Profiles.BELT[id]
	var armor=Color("#27373b") if guard else Profiles.ARMOR[id]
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
	# Buckles, carrier webbing, side pouches, backpack flap and radio.
	m.slab(Vector3(0,-0.226,-0.168),Vector3(0.088,0.055,0.025),Model.EDGE)
	m.slab(Vector3(0,-0.226,-0.184),Vector3(0.061,0.031,0.012),dark)
	for s in [-1,1]:
		for j in range(3):
			m.slab(Vector3(s*0.125,0.16-j*0.049,-0.191),Vector3(0.151,0.017,0.017),webbing)
			m.slab(Vector3(s*0.096,-0.032-j*0.052,0.267),Vector3(0.105,0.015,0.018),webbing)
		m.slab(Vector3(s*0.197,-0.159,0.019),Vector3(0.11,0.151,0.175),webbing,Vector3.ZERO,0.42)
		m.slab(Vector3(s*0.243,-0.122,0.023),Vector3(0.028,0.054,0.175),armor)
		m.slab(Vector3(s*0.085,0.013,0.267),Vector3(0.037,0.301,0.016),armor)
		m.slab(Vector3(s*0.085,0.02,0.28),Vector3(0.051,0.06,0.017),dark)
		m.slab(Vector3(s*0.085,0.02,0.291),Vector3(0.03,0.04,0.01),Model.EDGE)
	m.slab(Vector3(0,0.156,0.211),Vector3(0.337,0.071,0.118),webbing,Vector3.ZERO,0.52)
	m.cylinder(Vector3(-0.177,0.23,0.157),0.007,0.39,dark,Vector3(8,0,9))
	var head_start=m.vertices.size()
	m.cylinder(Vector3(0,0.235,0),0.135,0.132,uniform,Vector3.ZERO)
	m.oval(Vector3(0,0.404,-0.02),Vector3(0.291,0.352,0.302),dark)
	m.slab(Vector3(0,0.376,-0.11),Vector3(0.232,0.177,0.168),armor,Vector3.ZERO,0.62)
	match headgear:
		0: # Wide felt hat with a leather band and striped scarf.
			var felt=Color("#382d27") if dye==0 else hat
			m.oval(Vector3(0,0.521,-0.023),Vector3(0.602,0.043,0.533),felt,Vector3(-3,0,-6))
			m.cylinder(Vector3(0,0.576,-0.021),0.17,0.136,felt,Vector3(-3,0,-6),0.84)
			m.cylinder(Vector3(0,0.556,-0.021),0.174,0.025,webbing,Vector3(-3,0,-6))
			m.slab(Vector3(0,0.549,-0.2),Vector3(0.032,0.032,0.012),Model.BRASS,Vector3(0,0,45))
			for j in range(5):
				var r=0.135+0.009*j
				m.cylinder(Vector3(0,0.389-j*0.036,-0.066+j*0.007),r,0.055,Color("#4a4034"),Vector3(5,0,6),0.98)
				m.cylinder(Vector3(0,0.401-j*0.036,-0.067+j*0.007),r+0.002,0.008,Color("#c1ab84"),Vector3(5,0,6))
			m.slab(Vector3(-0.15,0.142,-0.208),Vector3(0.065,0.21,0.04),webbing,Vector3(4,0,-23))
		2: # Deep green hood, layered shoulders and a folded cape.
			m.oval(Vector3(0,0.433,0.012),Vector3(0.415,0.45,0.427),hat)
			m.oval(Vector3(0,0.48,-0.112),Vector3(0.35,0.271,0.254),armor)
			m.slab(Vector3(0,0.387,-0.172),Vector3(0.259,0.17,0.097),dark,Vector3.ZERO,0.65)
			m.slab(Vector3(0,-0.059,0.208),Vector3(0.45,0.62,0.11),uniform,Vector3(11,0,0),0.46)
			m.slab(Vector3(0,0.066,0.29),Vector3(0.26,0.053,0.015),accent)
			for j in range(3):
				m.oval(Vector3(0,0.273-j*0.049,0.018),Vector3(0.483+j*0.104,0.16,0.404),uniform.lightened(j*0.06))
		3: # Dark blue patrol uniform and red beret with metal insignia.
			m.oval(Vector3(0.031,0.557,-0.026),Vector3(0.416,0.191,0.38),Color("#892d2a") if dye==0 else hat,Vector3(0,0,-14))
			m.cylinder(Vector3(0,0.516,-0.015),0.177,0.028,dark,Vector3.ZERO)
			m.slab(Vector3(-0.078,0.564,-0.181),Vector3(0.048,0.053,0.022),Model.BRASS,Vector3(0,0,45),0.53)
			m.cylinder(Vector3(0.176,0.267,0.185),0.008,0.47,dark,Vector3(10,0,-5))
			m.slab(Vector3(0.15,0.135,-0.193),Vector3(0.106,0.109,0.061),dark)
			for i in range(3): m.slab(Vector3(0.15,0.111+i*0.023,-0.227),Vector3(0.076,0.008,0.012),webbing)
		_:
			m.oval(Vector3(0,0.515,-0.018),Vector3(0.373,0.256,0.399),hat)
			m.slab(Vector3(0,0.512,-0.11),Vector3(0.36,0.042,0.262),dark)
			m.slab(Vector3(0,0.575,-0.17),Vector3(0.072,0.08,0.036),armor)
			if not guard:
				for s in [-1,1]:
					m.slab(Vector3(s*0.093,0.566,-0.173),Vector3(0.086,0.038,0.05),webbing,Vector3(0,-s*28,0))
					m.slab(Vector3(s*0.286,0.183,-0.045),Vector3(0.19,0.158,0.266),armor,Vector3(0,0,-s*19),0.55)
	m.slab(Vector3(0,0.451,-0.166),Vector3(0.302,0.091,0.077),dark,Vector3.ZERO,0.65)
	for s in [-1,1]:
		m.slab(Vector3(s*0.069,0.452,-0.206),Vector3(0.124,0.061,0.012),accent.darkened(0.38),Vector3(0,s*-7,0),0.55)
		m.slab(Vector3(s*0.069,0.469,-0.216),Vector3(0.107,0.009,0.008),Color("#c1e7df"))
		m.oval(Vector3(s*0.155,0.43,-0.01),Vector3(0.081,0.16,0.135),armor)
		m.slab(Vector3(s*0.157,0.409,-0.039),Vector3(0.049,0.079,0.09),dark,Vector3.ZERO,0.35)
		for j in range(4):
			m.slab(Vector3(0.031*s,0.39-j*0.019,-0.202),Vector3(0.053,0.007,0.009),webbing,Vector3(0,0,s*19))
	m.cylinder(Vector3(0,0.254,0),0.131,0.145,armor,Vector3.ZERO)
	for i in range(head_start,m.vertices.size()):
		var delta=m.vertices[i]-Vector3(0,0.242,0)
		m.vertices[i]=Vector3(0,0.242,-0.018)+delta*Vector3(0.84,0.94,0.87)
	for s in [-1,1]:
		m.slab(Vector3(s*0.16,0.123,-0.142),Vector3(0.062,0.234,0.1),webbing,Vector3(0,0,s*-7))
		var shoulder=Vector3(s*0.262,0.127,-0.03)
		m.oval(shoulder,Vector3(0.207,0.255,0.255),uniform)
		m.slab(shoulder+Vector3(s*0.065,0.024,-0.017),Vector3(0.091,0.133,0.18),armor,Vector3(18,0,s*19),0.62)
		m.slab(shoulder+Vector3(s*0.111,0.025,-0.019),Vector3(0.008,0.05,0.106),accent,Vector3(18,0,s*19))
		m.slab(Vector3(s*0.169,0.095,-0.199),Vector3(0.07,0.095,0.057),dark)
		for j in range(3): m.slab(Vector3(s*0.171,0.125-0.022*j,-0.228),Vector3(0.052,0.006,0.01),Model.EDGE)
		m.cylinder(shoulder+Vector3(0,-0.054,-0.025),0.107,0.074,accent,Vector3(25,0,0))
		var elbow=Vector3(s*0.313,-0.1,-0.184)
		var wrist=Vector3(0.124,0.038,-0.34) if s>0 else Vector3(0.058,0.07,-0.629)
		m.oval((shoulder+elbow)/2,Vector3(0.172,0.361,0.172),uniform,Vector3(34,0,s*12))
		m.oval(elbow,Vector3(0.171,0.161,0.177),dark)
		var rot=Basis.looking_at(wrist-elbow).get_euler()*180/PI
		m.oval((wrist+elbow)*0.5,Vector3(0.151,0.144,wrist.distance_to(elbow)+0.097),uniform,rot)
		m.slab(wrist.lerp(elbow,0.24),Vector3(0.145,0.13,0.058),armor,rot,0.53)
		m.oval(wrist,Vector3(0.132,0.137,0.146),dark)
		for j in range(4):
			m.oval(wrist+Vector3(s*0.02,0.033-j*0.021,-0.054),Vector3(0.088,0.026,0.05),Model.GLOVE)
		m.cylinder((wrist+elbow)*0.5,0.082,0.026,webbing,(Basis.from_euler(rot*PI/180)*Basis(Vector3.RIGHT,PI/2)).get_euler()*180/PI)
	return baked(m,key)

static func limb(side: int,id: int,style: int,shin: bool) -> ArrayMesh:
	var key=Vector3i(-4+side if shin else -8+side,id,style&7)
	if outfits.has(key): return outfits[key]
	var m=Model.new()
	var pants=Model.OLIVE if id==Profiles.GUARD else Profiles.cloth(id,style)
	if not shin:
		m.cylinder(Vector3(0,-0.166,0),0.088,0.363,pants,Vector3.ZERO,1.22)
		m.oval(Vector3(0,0,0),Vector3(0.223,0.21,0.228),pants)
		for y in [-0.105,-0.25]: m.cylinder(Vector3(0,y,0),0.109,0.034,Model.GLOVE,Vector3.ZERO)
		m.slab(Vector3(0.094*side,-0.159,0),Vector3(0.095,0.173,0.164),pants.darkened(0.35),Vector3.ZERO,0.55)
		m.slab(Vector3(0.12*side,-0.115,0),Vector3(0.06,0.065,0.167),pants)
	else:
		m.cylinder(Vector3(0,-0.152,0.011),0.074,0.355,pants,Vector3(-6,0,0),1.2)
		m.oval(Vector3(0,-0.02,0),Vector3(0.19,0.204,0.195),pants)
		m.slab(Vector3(0,-0.024,-0.086),Vector3(0.156,0.153,0.078),Model.INK,Vector3.ZERO,0.61)
		m.slab(Vector3(0,-0.019,-0.122),Vector3(0.123,0.125,0.035),Model.BODY,Vector3.ZERO,0.64)
		m.cylinder(Vector3(0,-0.274,0.01),0.092,0.191,Model.RUBBER,Vector3.ZERO)
		m.slab(Vector3(0,-0.357,-0.046),Vector3(0.176,0.108,0.279),Model.RUBBER,Vector3.ZERO,0.57)
		m.slab(Vector3(0,-0.403,-0.046),Vector3(0.184,0.034,0.292),Model.INK)
		for j in range(4): m.slab(Vector3(0,-0.229-j*0.024,-0.086),Vector3(0.09,0.009,0.025),Model.GLOVE,Vector3(0,0,pow(-1,j)*9))
	return baked(m,key)

static func character(team: int,id:=0,colors: int=-1) -> Node3D:
	var model=Node3D.new()
	var upper=MeshInstance3D.new()
	upper.name="Upper"
	var style=Profiles.look(id,colors)
	upper.mesh=outfit(team,id,style)
	upper.position.y=1.15
	model.add_child(upper)
	for s in [-1,1]:
		var hip=MeshInstance3D.new()
		hip.name="Left" if s<0 else "Right"
		hip.mesh=limb(s,id,style,false)
		var shin=MeshInstance3D.new()
		shin.name="Shin"
		shin.mesh=limb(s,id,style,true)
		shin.position=Vector3(0,-0.38,0)
		hip.add_child(shin)
		hip.position=Vector3(s*0.122,0.8,0)
		model.add_child(hip)
	return model
