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

func cylinder_at(pos: Vector3,radius: float,top: float,height: float,material: Material,solid:=false) -> void:
	var parent: Node3D
	if solid:
		var body=StaticBody3D.new()
		var s=CollisionShape3D.new()
		var shape=CylinderShape3D.new()
		shape.radius=radius
		shape.height=height
		s.shape=shape
		body.add_child(s)
		parent=body
	else:
		parent=Node3D.new()
	parent.position=pos
	terrain.add_child(parent)
	var cylinder=CylinderMesh.new()
	cylinder.top_radius=top
	cylinder.bottom_radius=radius
	cylinder.height=height
	cylinder.radial_segments=8
	Visuals.mesh(parent,cylinder,Vector3.ZERO,material)

func add_tree(p: Vector3,h: float) -> void:
	cylinder_at(p+Vector3.UP*h/2,0.30,0.16,h,bark,true)
	if coast:
		# Palm fronds fan out from the crown.
		for i in range(7):
			var angle=float(i)*TAU/7+rng.randf_range(-0.15,0.15)
			var frond=SphereMesh.new()
			frond.radius=0.55
			frond.height=2.7
			frond.radial_segments=7
			frond.rings=3
			var m=Visuals.mesh(terrain,frond,p+Vector3.UP*h+Vector3(cos(angle),0,sin(angle))*1.12,leaf_light)
			m.rotation=Vector3(0,-angle,deg_to_rad(62))
			m.scale=Vector3(0.58,1,0.32)
	else:
		for i in range(3):
			var crown=p+Vector3(rng.randf_range(-0.65,0.65),h+float(i)*0.46,rng.randf_range(-0.65,0.65))
			Visuals.ball(terrain,crown,1.65-float(i)*0.18,2.4,leaf if i==0 else leaf_light)
		cylinder_at(p+Vector3.UP*(h-0.8),1.85,0.15,2.6,leaf)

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
	sun.directional_shadow_max_distance=45.0
	terrain.add_child(sun)
	var extent=float(map_data["extent"])
	if map_id=="relay_cay":
		preload("res://scripts/relay.gd").new().build(self)
		return
	box_at(Vector3(0,-0.5,0),Vector3(extent*2,1,extent*2),soil,true)
	box_at(Vector3(0,0.015,0),Vector3(4.6,0.03,extent*1.88),sand)
	box_at(Vector3(0,0.02,0),Vector3(extent*1.88,0.035,4.6),sand)
	for side in [-1,1]:
		box_at(Vector3(side*extent,1,0),Vector3(1,2,extent*2),rock,true)
		if not coast or side<0:
			box_at(Vector3(0,1,side*extent),Vector3(extent*2,2,1),rock,true)
	if coast:
		box_at(Vector3(0,-0.46,extent+29),Vector3(extent*3.1,0.15,60),Land.ocean())
		for x in [-14,14]:
			container_at(Vector3(x,0,-8),Color("#8c6747"))
			container_at(Vector3(x+3,0,10),Color("#4c7776"))
		box_at(Vector3(0,0.3,0),Vector3(7,0.6,7),rock,true)
	else:
		for x in [-12,12]:
			for z in [-12,12]:
				container_at(Vector3(x,0,z),Color("#677c6a"))
				box_at(Vector3(x+3,0.85,z+4),Vector3(2.5,1.7,2.5),rock,true)
		box_at(Vector3(0,1.1,0),Vector3(3.2,2.2,3.2),metal,true)
	for i in range(int(map_data["trees"])):
		var p=Vector3(rng.randf_range(-extent+5,extent-5),0,rng.randf_range(-extent+5,extent-5))
		if abs(p.x)<4 or abs(p.z)<4 or (abs(p.x)<25 and abs(p.z)<25) or near_spawn(p): continue
		add_tree(p,rng.randf_range(3.4,6.6))
	for i in range(68):
		var p=Vector3(rng.randf_range(-extent+4,extent-4),0.35,rng.randf_range(-extent+4,extent-4))
		if abs(p.x)>4 and abs(p.z)>4 and p.length()>30 and not near_spawn(p):
			if i%3==0:
				box_at(p,Vector3(rng.randf_range(0.8,1.9),0.7,rng.randf_range(0.8,1.8)),rock,true)
			else:
				Visuals.ball(terrain,p,0.8,0.8,leaf_light,Vector3(1.0,0.6,1.25))
	for i in range(18):
		var p=Vector3(rng.randf_range(-extent+6,extent-6),0.045,rng.randf_range(-extent+6,extent-6))
		if abs(p.x)>5 and abs(p.z)>5:
			box_at(p,Vector3(rng.randf_range(1,4),0.02,rng.randf_range(1,3)),mat(Color("#65724a")))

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
