extends Node3D
## Deterministic original map visuals and collisions. Every peer builds the same map.
const Catalog=preload("res://scripts/catalog.gd")
const Visuals=preload("res://scripts/visuals.gd")
var map_id: String="relay_cay"
var map_data: Dictionary
var terrain: Node3D
var rng=RandomNumberGenerator.new()
var soil: StandardMaterial3D
var bark: StandardMaterial3D
var leaf: StandardMaterial3D
var leaf_light: StandardMaterial3D
var rock: StandardMaterial3D
var metal: StandardMaterial3D
var sand: StandardMaterial3D
var coast:=false
var towers: Array[Vector3]=[]
const Land=preload("res://scripts/landscape.gd")

func _ready() -> void:
	load_map(map_id)

func load_map(id: String) -> bool:
	var data=Catalog.read_map(id)
	if data.is_empty(): return false
	if is_instance_valid(terrain):
		remove_child(terrain)
		terrain.queue_free()
	terrain=Node3D.new()
	terrain.name="Terrain"
	add_child(terrain)
	map_id=id
	towers.clear()
	map_data=data
	rng.seed=int(data["seed"])
	coast=data["biome"] in ["coast","island"]
	soil=mat(Color("#8f9868") if coast else Color("#526948"))
	bark=mat(Color("#695844"))
	leaf=mat(Color("#325d43"))
	leaf_light=mat(Color("#578155") if coast else Color("#3d704d"))
	rock=mat(Color("#777d70"))
	metal=mat(Color("#4b6061"))
	sand=mat(Color("#baae82") if coast else Color("#90866c"))
	Land.texture(soil,Land.GRASS,0.42)
	Land.texture(sand,Land.DIRT,0.27,Color("#ffe6d2"))
	Land.texture(rock,Land.ROCK,0.45)
	Land.texture(bark,Land.WOOD,0.41,Color("#93735a"))
	build()
	return true

func mat(color: Color) -> StandardMaterial3D:
	return Visuals.material(color)

func box_at(pos: Vector3, size: Vector3, material: Material, solid:=false) -> Node3D:
	var parent: Node3D
	if solid:
		var body=StaticBody3D.new()
		var shape=CollisionShape3D.new()
		var b=BoxShape3D.new()
		b.size=size
		shape.shape=b
		body.add_child(shape)
		parent=body
	else:
		parent=Node3D.new()
	parent.position=pos
	terrain.add_child(parent)
	Visuals.box(parent,Vector3.ZERO,size,material)
	return parent

func container_at(p: Vector3, color: Color) -> void:
	var body=box_at(p+Vector3.UP*1.25,Vector3(4.5,2.5,2.3),mat(color),true)
	for i in range(10):
		var x=-2.0+float(i)*0.44
		for side in [-1,1]:
			Visuals.box(body,Vector3(x,0,side*1.16),Vector3(0.055,2.35,0.06),metal)
	Visuals.box(body,Vector3(0,1.27,0),Vector3(4.6,0.08,2.4),rock)
	Visuals.box(body,Vector3(2.26,0,0),Vector3(0.03,1.85,1.8),metal)

func build() -> void:
	var env=WorldEnvironment.new()
	var e=Environment.new()
	e.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	sky.sky_material=Land.sky()
	Land.mountains(terrain)
	e.sky=sky
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#d0e3f0")
	e.ambient_light_energy=0.47
	e.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	e.fog_enabled=true
	e.fog_light_color=Color("#8bb8c2")
	e.fog_sky_affect=0.08
	e.fog_density=0.00395 if coast else 0.0058
	env.environment=e
	terrain.add_child(env)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-39,-58,0)
	sun.light_color=Color("#fff1d2")
	sun.light_energy=0.96
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=36.0 if OS.has_feature("mobile") else 45.0
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if map_id=="green_refuge":
		sun.light_color=Color("#ffe6b7")
		sun.rotation_degrees=Vector3(-37,54,0)
		e.fog_light_color=Color("#91aca2")
	elif map_id=="tidal_watch":
		sun.rotation_degrees=Vector3(-29,46,0)
		sun.light_color=Color("#ffe3c3")
	terrain.add_child(sun)
	if map_id=="relay_cay":
		preload("res://scripts/relay.gd").new().build(self)
	else:
		preload("res://scripts/fronts.gd").new().build(self)

func submerged(pos: Vector3) -> bool:
	if pos.y < -6: return true
	if not coast or pos.y > -1.85: return false
	var edge=float(map_data.extent)
	return maxf(absf(pos.x),absf(pos.z))>edge if map_id=="relay_cay" else pos.z>edge

func spawn_point(slot: int) -> Vector3:
	var p: Array=map_data["spawn_points"][slot%map_data["spawn_points"].size()]
	return Vector3(float(p[0]),0.05,float(p[2]))

func near_spawn(pos: Vector3) -> bool:
	for i in range(8):
		if pos.distance_squared_to(spawn_point(i))<12: return true
	return false
