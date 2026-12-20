extends Node3D
## Deterministic original map. Only generated primitive meshes; no external game assets.
const MAP_FILE = "res://maps/green_refuge.json"
var map_data: Dictionary
var rng = RandomNumberGenerator.new()
var soil: StandardMaterial3D
var bark: StandardMaterial3D
var leaf: StandardMaterial3D
var rock: StandardMaterial3D
var metal: StandardMaterial3D
var sand: StandardMaterial3D

func _ready() -> void:
	map_data = JSON.parse_string(FileAccess.get_file_as_string(MAP_FILE))
	rng.seed = int(map_data["seed"])
	soil = mat(Color("#59754b"))
	bark = mat(Color("#65513d"))
	leaf = mat(Color("#325d43"))
	rock = mat(Color("#647273"))
	metal = mat(Color("#4b6061"))
	sand = mat(Color("#8d8263"))
	build()

func mat(color: Color) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m

func box_at(pos: Vector3, size: Vector3, material: Material, solid := false) -> Node3D:
	var parent: Node3D
	if solid:
		var body = StaticBody3D.new()
		var shape = CollisionShape3D.new()
		var b = BoxShape3D.new()
		b.size = size
		shape.shape = b
		body.add_child(shape)
		parent = body
	else:
		parent = Node3D.new()
	parent.position = pos
	add_child(parent)
	var mesh = MeshInstance3D.new()
	var bmesh = BoxMesh.new()
	bmesh.size = size
	mesh.mesh = bmesh
	mesh.material_override = material
	parent.add_child(mesh)
	return parent

func cylinder_at(pos: Vector3, radius: float, top: float, height: float, material: Material, solid := false) -> void:
	var parent: Node3D
	if solid:
		var body = StaticBody3D.new()
		var s = CollisionShape3D.new()
		var shape = CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		s.shape = shape
		body.add_child(s)
		parent = body
	else:
		parent = Node3D.new()
	parent.position = pos
	add_child(parent)
	var mesh = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 8
	mesh.mesh = cylinder
	mesh.material_override = material
	parent.add_child(mesh)

func build() -> void:
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#47798d")
	sky_mat.sky_horizon_color = Color("#b1c9bd")
	sky_mat.ground_bottom_color = Color("#43584c")
	sky_mat.ground_horizon_color = Color("#a6bba9")
	sky.sky_material = sky_mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#c8dcd4")
	e.ambient_light_energy = 0.75
	e.fog_enabled = true
	e.fog_light_color = Color("#a0b7ad")
	e.fog_density = 0.009
	env.environment = e
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-35,0)
	sun.light_color = Color("#fff1d2")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	var extent = float(map_data["extent"])
	box_at(Vector3(0,-0.5,0), Vector3(extent*2,1,extent*2), soil,true)
	box_at(Vector3(0,0.015,0),Vector3(5,0.03,105),sand)
	box_at(Vector3(0,0.02,0),Vector3(105,0.035,5),sand)
	for side in [-1,1]:
		box_at(Vector3(side*extent,1,0),Vector3(1,2,extent*2),rock,true)
		box_at(Vector3(0,1,side*extent),Vector3(extent*2,2,1),rock,true)
	# Broken research outpost with multiple entrances and cover.
	for x in [-12,12]:
		for z in [-12,12]:
			box_at(Vector3(x,1.3,z),Vector3(7,2.6,1),metal,true)
			box_at(Vector3(x+3,0.85,z+4),Vector3(2.5,1.7,2.5),rock,true)
	box_at(Vector3(0,1.1,0),Vector3(3.2,2.2,3.2),metal,true)
	for i in range(int(map_data["trees"])):
		var p = Vector3(rng.randf_range(-53,53),0,rng.randf_range(-53,53))
		if abs(p.x)<5 or abs(p.z)<5 or (abs(p.x)<25 and abs(p.z)<25):
			continue
		var h = rng.randf_range(3.4,6.6)
		cylinder_at(p+Vector3.UP*h/2,0.32,0.19,h,bark,true)
		cylinder_at(p+Vector3.UP*(h+0.6),2.1,0.15,3.4,leaf)
		cylinder_at(p+Vector3.UP*(h-0.8),2.5,0.15,3.2,leaf)
	for i in range(32):
		var p = Vector3(rng.randf_range(-51,51),0.45,rng.randf_range(-51,51))
		if abs(p.x)>4 and abs(p.z)>4 and p.length()>30:
			box_at(p,Vector3(rng.randf_range(1,2.7),0.9,rng.randf_range(1,2.7)),rock,true)

func spawn_point(slot: int) -> Vector3:
	var p: Array = map_data["spawn_points"][slot % map_data["spawn_points"].size()]
	return Vector3(float(p[0]),0.05,float(p[2]))
