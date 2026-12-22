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

const Model=preload("res://scripts/scout.gd")
const Profiles=preload("res://scripts/identities.gd")
const TEAM_COLORS=["#32cfca","#ffb14d","#b79bff","#fd6a4d","#d3ed71","#5eb4fc","#de8451","#82d294"]
static var outfits={}

static var fabric: ShaderMaterial
static func baked(m, key: Vector3i) -> ArrayMesh:
	if not fabric:
		fabric=ShaderMaterial.new()
		fabric.shader=preload("res://textures/gear.gdshader")
		fabric.set_shader_parameter("fabric",preload("res://textures/grass.webp"))
		fabric.set_shader_parameter("portraits",preload("res://textures/scouts.webp"))
	var surface=m.finish()
	surface.surface_set_material(0,fabric)
	if outfits.size()>56: outfits.clear()
	outfits[key]=surface
	return surface

static func outfit(team: int,id: int,style: int) -> ArrayMesh:
	var key=Vector3i(team,id,style)
	if outfits.has(key): return outfits[key]
	var m=Model.new()
	m.assign(id,style,Color(TEAM_COLORS[posmod(team,TEAM_COLORS.size())]))
	m.body()
	return baked(m,key)

static func limb(side: int,id: int,style: int,shin: bool) -> ArrayMesh:
	var key=Vector3i(-4+side if shin else -8+side,id,style&7)
	if outfits.has(key): return outfits[key]
	var m=Model.new()
	m.assign(id,style,Color.WHITE)
	m.legs(side,shin)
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
		hip.position=Vector3(s*0.109,0.8,0)
		model.add_child(hip)
	return model
