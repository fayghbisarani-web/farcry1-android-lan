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

static func rifle() -> Node3D:
	var gun=Node3D.new()
	var dark=material(Color("#252d31"),0.25)
	var alloy=material(Color("#657274"),0.38)
	var grip=material(Color("#151c1c"))
	var trim=material(Color("#8ab9ac"),0.2)
	box(gun,Vector3(0,0,0),Vector3(0.13,0.12,0.40),dark)
	box(gun,Vector3(0,0.048,-0.05),Vector3(0.095,0.048,0.34),alloy)
	box(gun,Vector3(0,0,-0.31),Vector3(0.14,0.10,0.22),dark)
	for z in [-0.39,-0.32,-0.25]:
		box(gun,Vector3(0,0.052,z),Vector3(0.155,0.018,0.022),alloy)
	tube(gun,Vector3(0,0,-0.48),0.025,0.14,alloy,Vector3(90,0,0))
	tube(gun,Vector3(0,0,-0.54),0.039,0.05,dark,Vector3(90,0,0))
	box(gun,Vector3(0,-0.12,-0.04),Vector3(0.09,0.18,0.105),grip,Vector3(-8,0,0))
	box(gun,Vector3(0,-0.09,0.12),Vector3(0.075,0.15,0.065),grip,Vector3(14,0,0))
	box(gun,Vector3(0,-0.02,0.25),Vector3(0.12,0.115,0.20),alloy)
	box(gun,Vector3(0,0.095,-0.14),Vector3(0.09,0.052,0.075),dark)
	box(gun,Vector3(0,0.10,-0.08),Vector3(0.055,0.025,0.015),trim)
	for side in [-1,1]:
		box(gun,Vector3(0.038*side,0.123,-0.14),Vector3(0.014,0.056,0.052),grip)
		box(gun,Vector3(0.038*side,0.143,-0.113),Vector3(0.009,0.008,0.006),trim)
		box(gun,Vector3(0.066*side,0.003,0.04),Vector3(0.006,0.056,0.155),grip)
	for i in range(6):
		box(gun,Vector3(0,0.075,0.1-i*0.027),Vector3(0.104,0.012,0.015),grip)
	box(gun,Vector3(0,0.088,-0.407),Vector3(0.014,0.074,0.018),grip)
	box(gun,Vector3(0,0.12,-0.395),Vector3(0.012,0.012,0.007),material(Color("#f28a36")))
	return gun

static func character(team: int) -> Node3D:
	var model=Node3D.new()
	var colors=[Color("#51c2b9"),Color("#e4a95c"),Color("#a8a2e9"),Color("#e07987"),Color("#d0d5a7"),Color("#69a3c8"),Color("#ad805f"),Color("#a2ca85")]
	var uniform=material(Color("#535d4d"))
	var team_mat=material(colors[posmod(team,colors.size())])
	var armor=material(Color("#27373b"))
	var face=material(Color("#ad8869"))
	var boots=material(Color("#303a38"))
	ball(model,Vector3(0,1.08,0),0.28,0.64,uniform,Vector3(1,1,0.66))
	box(model,Vector3(0,1.12,-0.12),Vector3(0.42,0.42,0.18),armor)
	box(model,Vector3(0,1.31,-0.225),Vector3(0.36,0.075,0.03),team_mat)
	box(model,Vector3(0,1.10,0.19),Vector3(0.34,0.39,0.16),armor)
	ball(model,Vector3(0,1.57,0),0.14,0.25,face)
	ball(model,Vector3(0,1.66,0),0.18,0.16,armor)
	box(model,Vector3(0,1.60,-0.126),Vector3(0.23,0.075,0.045),team_mat)
	for sign in [-1,1]:
		var hip=Node3D.new()
		hip.name="Left" if sign<0 else "Right"
		hip.position=Vector3(sign*0.135,0.79,0)
		model.add_child(hip)
		box(hip,Vector3(0,-0.37,0),Vector3(0.20,0.65,0.22),uniform)
		box(hip,Vector3(0,-0.67,-0.06),Vector3(0.21,0.18,0.3),boots)
		box(model,Vector3(sign*0.32,1.12,-0.06),Vector3(0.14,0.39,0.15),uniform,Vector3(-24,0,sign*10))
		box(model,Vector3(sign*0.24,0.94,-0.26),Vector3(0.13,0.15,0.29),armor)
	var weapon=rifle()
	model.add_child(weapon)
	weapon.position=Vector3(0.20,1.04,-0.35)
	weapon.scale=Vector3.ONE*0.85
	return model
