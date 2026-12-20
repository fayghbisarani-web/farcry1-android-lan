extends RefCounted
## Relay Cay. The same seeded terrain is built offline and on every LAN peer.
const V=preload("res://scripts/visuals.gd")
const RADIO=Vector3(0,0,-11)
const EXIT=Vector3(30,0,20)
const PATROLS=[
	[Vector3(-6,0,9),Vector3(7,0,9)],
	[Vector3(-7.5,0,-13),Vector3(-7.5,0,4)],
	[Vector3(8,0,4),Vector3(8,0,-14)],
	[Vector3(5,0,-16),Vector3(-5,0,-16)]
]
var a
var rng: RandomNumberGenerator
var batches={}
var cube=BoxMesh.new()
var boulder=SphereMesh.new()
var trunk=CylinderMesh.new()
var frond=ArrayMesh.new()
var timber=V.material(Color("#855637"))
var steel=V.material(Color("#293e42"),0.22)
var ivory=V.material(Color("#f7e8ba"))
var orange=V.material(Color("#ff6028"))
var teal=V.material(Color("#197771"))
var gold=V.material(Color("#ffb632"))
var khaki=V.material(Color("#a38a55"))
var jade=V.material(Color("#245b39"))
var lime=V.material(Color("#6d9c33"))
var moss=V.material(Color("#428638"))
var basalt=V.material(Color("#565e56"))
var path=V.material(Color("#c09e68"))

# Tileable noise at two scales. Use world coordinates so long roads, ramps
# and small crates retain the same texture scale without UV stretching.
func grain(mat: StandardMaterial3D,scale_factor: float) -> void:
	var noise=FastNoiseLite.new()
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=0.042
	noise.fractal_octaves=5
	var img=noise.get_seamless_image(128,128)
	img.convert(Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var val=img.get_pixel(x,y).r
			var v=clampf(0.65+0.38*val+0.08*noise.get_noise_2d(x*14.0,y*14.0),0.50,1.0)
			img.set_pixel(x,y,Color(v,v,v))
	img.generate_mipmaps()
	mat.albedo_texture=ImageTexture.create_from_image(img)
	mat.uv1_triplanar=true
	mat.uv1_world_triplanar=true
	mat.uv1_scale=Vector3.ONE*scale_factor

func build(arena) -> void:
	a=arena
	rng=a.rng
	boulder.radial_segments=7
	boulder.rings=3
	trunk.radial_segments=7
	trunk.top_radius=0.11
	trunk.bottom_radius=0.22
	trunk.height=1.0
	make_frond()
	var e=float(a.map_data.extent)
	var ground=V.material(Color("#658239"))
	grain(ground,0.076)
	grain(path,0.13)
	grain(timber,0.33)
	a.box_at(Vector3(0,-0.52,0),Vector3(e*2,1.04,e*2),ground,true)
	# Split the flat ground into a central track, beach and a timber lookout.
	block(Vector3(0,0.008,0),Vector3(4.5,0.012,83),path)
	var rut=V.material(Color("#95724a"))
	rut.albedo_texture=path.albedo_texture
	rut.uv1_triplanar=true
	rut.uv1_world_triplanar=true
	rut.uv1_scale=path.uv1_scale
	for s in [-1,1]:
		block(Vector3(1.13*s,0.017,0),Vector3(0.32,0.006,83),rut)
	block(Vector3(0,0.015,-11),Vector3(56,0.014,4.6),khaki)
	block(Vector3(34,0.01,0),Vector3(16,0.015,84),path)
	block(Vector3(27,0.008,0),Vector3(3.2,0.015,82),khaki)
	block(Vector3(0,-0.42,0),Vector3(650,0.08,650),V.material(Color("#108c99")))
	var foam=V.material(Color("#a0e9d2"))
	for i in range(100):
		block(Vector3(rng.randf_range(42.4,86),-0.36,rng.randf_range(-64,64)),Vector3(0.13,0.02,rng.randf_range(0.7,5.5)),foam)
	for i in range(32):
		var angle=i*TAU/32
		var distance=rng.randf_range(75,115)
		var height=rng.randf_range(20,54) if cos(angle)<0.6 else rng.randf_range(4,17)
		place(boulder,basalt if i%3==0 else jade,Vector3(cos(angle)*distance,-4,sin(angle)*distance),Vector3(50,height,42))
	for s in [-1,1]:
		block(Vector3(s*e,0.55,0),Vector3(0.6,1.1,e*2),timber,true)
		block(Vector3(0,0.55,s*e),Vector3(e*2,1.1,0.6),timber,true)
		for j in range(-40,41,5):
			block(Vector3(s*41.7,0.8,j),Vector3(0.4,1.6,0.4),steel)
			block(Vector3(j,0.8,s*41.7),Vector3(0.4,1.6,0.4),steel)
	ridge()
	station()
	# Staggered lines of cover leave the four patrol lanes traversable.
	for p in [Vector3(-5,0,20),Vector3(6,0,16),Vector3(-4,0,4),Vector3(4,0,-3),
			Vector3(-4,0,-21),Vector3(6,0,-26),Vector3(17,0,9),Vector3(20,0,-18),
			Vector3(27,0,-4),Vector3(32,0,10),Vector3(-24,0,-7),Vector3(-22,0,9)]:
		crate(p,1.9)
		crate(p+Vector3(1.76,0,0.55),1.16)
	for p in [Vector3(14,0,-6),Vector3(14,0,17),Vector3(-25,0,16),Vector3(-22,0,-19)]:
		a.container_at(p,Color("#aa5136") if p.z<0 else Color("#276e68"))
	for i in range(int(a.map_data.trees)):
		var p=Vector3(rng.randf_range(-40,40),0,rng.randf_range(-40,40))
		if a.near_spawn(p) or abs(p.x)<10 or (p.x<0 and p.x>-19 and abs(p.z)<21): continue
		if p.x>25 and i%3!=0 or p.distance_to(EXIT)<5: continue
		if abs(p.z+11)<2.7 or abs(p.z-20)<2: continue
		palm(p,rng.randf_range(4.0,8.5))
	for p in [Vector3(-8,0,24),Vector3(10,0,22),Vector3(-10,0,-23),Vector3(12,0,-22),Vector3(28,0,14),Vector3(33,0,24)]:
		palm(p,7.3)
	for i in range(265):
		var p=Vector3(rng.randf_range(-40,26),0,rng.randf_range(-40,40))
		if abs(p.x)<3 or abs(p.z+11)<3 or (p.x<-9 and p.x>-19 and abs(p.z)<20): continue
		var size=rng.randf_range(0.38,1.25)
		fan(p,size,5,true)
	verge()
	flush()

func verge() -> void:
	# Non-colliding verge and horizon trees have their own visual seed.
	var visual_rng=RandomNumberGenerator.new()
	visual_rng.seed=19338
	for i in range(180):
		var s=1 if i%2 else -1
		var z=visual_rng.randf_range(-40,40)
		var size=visual_rng.randf_range(0.16,0.85)
		var x=s*visual_rng.randf_range(2.1,3.8)
		if abs(z+11)<2.5: continue
		block(Vector3(x,0.008,z),Vector3(size,0.01,size*1.25),path,false,Vector3(0,z,0))
		if i%4==0:
			place(boulder,basalt,Vector3(x,0,z),Vector3(size*0.68,size*0.18,size*0.55))
		else: fan(Vector3(x,0,z),size,5,true)
	for i in range(124):
		var p=Vector3(visual_rng.randf_range(-52,39),0,visual_rng.randf_range(44,59)*(-1 if i%2 else 1))
		if i%3==0: p=Vector3(visual_rng.randf_range(-58,-44),0,visual_rng.randf_range(-47,47))
		var h=visual_rng.randf_range(5.5,15)
		place(trunk,timber,p+Vector3.UP*h/2,Vector3(1.85,h,1.85))
		place(boulder,jade,p+Vector3.UP*(h-1.6),Vector3(8.2,3.5,8))
		place(boulder,moss if i%4==0 else jade,p+Vector3.UP*h,Vector3(7,3.2,6))
	for i in range(92):
		var p=Vector3(visual_rng.randf_range(-39,24),0,visual_rng.randf_range(-39,39))
		if abs(p.x)<4 or abs(p.z+11)<3 or (p.x<-9 and p.x>-19 and abs(p.z)<20): continue
		for j in range(4): fan(p+Vector3(j*0.44,0,j*0.51),visual_rng.randf_range(0.5,1.45),5,true)

# All repeated decorative geometry uses one draw per mesh/material pair.
func place(mesh: Mesh,mat: Material,p: Vector3,s: Vector3,rot:=Vector3.ZERO) -> void:
	var key=[mesh,mat]
	if not batches.has(key): batches[key]=[mesh,mat,[]]
	batches[key][2].append(Transform3D(Basis.from_euler(rot).scaled_local(s),p))

func flush() -> void:
	for batch in batches.values():
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=batch[0]
		m.instance_count=batch[2].size()
		for i in range(m.instance_count): m.set_instance_transform(i,batch[2][i])
		var node=MultiMeshInstance3D.new()
		node.multimesh=m
		node.material_override=batch[1]
		a.terrain.add_child(node)

func block(p: Vector3,s: Vector3,mat: Material,solid:=false,rot:=Vector3.ZERO) -> void:
	place(cube,mat,p,s,rot)
	if solid:
		var body=StaticBody3D.new()
		var hit=CollisionShape3D.new()
		hit.shape=BoxShape3D.new()
		hit.shape.size=s
		body.add_child(hit)
		body.position=p
		body.rotation=rot
		a.terrain.add_child(body)

func make_frond() -> void:
	# Two ridged, tapered surfaces on either side of a curved midrib.
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for mat in [jade,moss,lime]: mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	for i in range(6):
		var u=i/6.0
		var v=(i+1)/6.0
		var start=Vector3(u,0.94*u-1.10*u*u,0)
		var end=Vector3(v,0.94*v-1.10*v*v,0)
		for s in [-1,1]:
			var edge=start+Vector3(0,-0.05,s*0.16)*sin(PI*u)
			var tip=end+Vector3(0,-0.05,s*0.16)*sin(PI*v)
			var verts=[start,end,tip,start,tip,edge]
			if s<0: verts.reverse()
			for vert in verts: surface.add_vertex(vert)
	surface.generate_normals()
	frond=surface.commit()

func fan(p: Vector3,length: float,count: int,understory: bool) -> void:
	var start=rng.randf_range(0,TAU)
	for i in range(count):
		var angle=start+i*TAU/count+rng.randf_range(-0.15,0.15)
		var rise=rng.randf_range(0.38,1.12) if understory else rng.randf_range(-0.23,0.42)
		var size=length*rng.randf_range(0.8,1.2)
		place(frond,[jade,moss,lime][i%3],p,Vector3(size,size,size),Vector3(0,angle,rise))

func palm(p: Vector3,h: float) -> void:
	place(trunk,timber,p+Vector3.UP*h/2,Vector3(1,h,1))
	var body=StaticBody3D.new()
	var hit=CollisionShape3D.new()
	hit.shape=CylinderShape3D.new()
	hit.shape.height=h
	hit.shape.radius=0.18
	body.add_child(hit)
	body.position=p+Vector3.UP*h/2
	a.terrain.add_child(body)
	fan(p+Vector3.UP*h,h*0.45,10,false)
	fan(p,1.4,7,true)

func crate(p: Vector3,h: float) -> void:
	block(p+Vector3.UP*h/2,Vector3(h,h,h),timber,true)
	for side in [-1,1]:
		block(p+Vector3(side*h*0.36,h*0.5,0),Vector3(0.14,h+0.03,h+0.04),steel)
		block(p+Vector3(0,h*0.74,side*(h/2+0.01)),Vector3(h*0.44,0.14,0.025),ivory)

func ridge() -> void:
	block(Vector3(-14,1.5,0),Vector3(7,3,18),timber,true)
	for side in [-1,1]:
		var angle=atan(3.0/10.0)*side
		var normal=Basis(Vector3.RIGHT,angle)*Vector3.UP
		block(Vector3(-14,1.5,14*side)-normal*0.15,Vector3(7,0.3,sqrt(109.0)),khaki,true,Vector3(angle,0,0))
		for z in [-7,-2,3,8]:
			block(Vector3(-14+side*3.3,3.54,z),Vector3(0.32,1.08,1.9),steel,true)
			block(Vector3(-14+side*3.3,4.09,z),Vector3(0.33,0.06,1.93),gold)
	for z in range(-8,9):
		block(Vector3(-14,3.01,z),Vector3(6.96,0.02,0.075),khaki)

func station() -> void:
	for s in [-1,1]:
		for z in [-14,-8]:
			block(Vector3(5*s,1.9,z),Vector3(0.32,3.8,0.32),steel,true)
			block(Vector3(5*s,1.8,z),Vector3(0.34,0.45,0.34),gold)
		block(Vector3(5*s,1.15,-11),Vector3(0.3,2.3,2.9),teal,true)
		block(Vector3(3.6*s,0.57,-7.9),Vector3(2.9,1.14,0.4),teal,true)
		block(Vector3(2.8*s,4.0,-11),Vector3(5.85,0.22,7.8),teal,true,Vector3(0,0,-0.15*s))
		block(Vector3(2.8*s,4.0,-7.06),Vector3(5.86,0.26,0.13),ivory,false,Vector3(0,0,-0.15*s))
	for i in range(9):
		block(RADIO+Vector3.UP*(4.8+i*1.1),Vector3(0.25,1.12,0.25),orange if i%2==0 else ivory)
	for i in range(3):
		block(RADIO+Vector3.UP*(10.7+i*1.2),Vector3(3-i*0.66,0.13,0.16),steel)
	block(RADIO+Vector3.UP*0.7,Vector3(1.8,1.4,1.1),steel,true)
	block(RADIO+Vector3.UP*1.45,Vector3(1.9,0.16,1.2),gold)
	block(RADIO+Vector3(0,0.96,0.57),Vector3(1.18,0.45,0.07),teal)
	for x in [-0.38,0,0.38]: block(RADIO+Vector3(x,0.96,0.63),Vector3(0.17,0.17,0.08),ivory)
	for s in [-1,1]:
		block(EXIT+Vector3(2.4*s,1.85,0),Vector3(0.15,3.7,0.15),steel,true)
		block(EXIT+Vector3(2.4*s+0.6,3.2,0),Vector3(1.3,0.84,0.07),orange)
		block(EXIT+Vector3(0,0.03,1.8*s),Vector3(4.8,0.025,0.32),ivory)
