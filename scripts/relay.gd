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
var lime=V.material(Color("#719333"))
var moss=V.material(Color("#3a6e2c"))
var basalt=V.material(Color("#565e56"))
const Land=preload("res://scripts/landscape.gd")
var palm_leaf=Land.palm_leaf()
var tuft=Land.tuft()
var scarlet=V.material(Color("#ee4926"))
var flower=V.material(Color("#ffac1c"))
var bark=V.material(Color("#66523e"))

func prepare(arena) -> void:
	a=arena
	rng=a.rng
	boulder.radial_segments=7
	boulder.rings=3
	trunk.radial_segments=7
	trunk.top_radius=0.11
	trunk.bottom_radius=0.22
	trunk.height=1.0
	make_frond()
	Land.texture(timber,Land.WOOD,0.53,Color("#d6bd99"))
	Land.texture(bark,Land.WOOD,0.42,Color("#ac9781"))
	Land.texture(basalt,Land.ROCK,0.65)
	Land.texture(khaki,Land.WOOD,0.37,Color("#b9a990"))
	Land.texture(teal,Land.ROCK,0.32,Color("#57836b"))

func build(arena) -> void:
	prepare(arena)
	var e=float(a.map_data.extent)
	a.box_at(Vector3(0,-0.52,0),Vector3(e*2,1.04,e*2),Land.ground(),true)
	block(Vector3(0,-0.42,0),Vector3(550,0.08,550),Land.ocean())
	for s in [-1,1]:
		for j in range(-40,41,10):
			block(Vector3(s*41.7,0.43,j),Vector3(0.17,0.86,0.17),steel)
			block(Vector3(j,0.43,s*41.7),Vector3(0.17,0.86,0.17),steel)
	ridge()
	station()
	# Staggered lines of cover leave the four patrol lanes traversable.
	for p in [Vector3(-5,0,20),Vector3(6,0,16),Vector3(-4,0,4),Vector3(4,0,-3),
			Vector3(-4,0,-21),Vector3(6,0,-26),Vector3(12,0,9),Vector3(20,0,-18),
			Vector3(27,0,-4),Vector3(32,0,10),Vector3(-24,0,-7),Vector3(-22,0,9)]:
		crate(p,1.9)
		crate(p+Vector3(1.76,0,0.55),1.16)
	for p in [Vector3(14,0,-6),Vector3(14,0,17),Vector3(-25,0,16),Vector3(-22,0,-19)]:
		a.container_at(p,Color("#aa5136") if p.z<0 else Color("#276e68"))
	for i in range(int(a.map_data.trees)):
		var p=Vector3(rng.randf_range(-40,40),0,rng.randf_range(-40,40))
		if (absf(p.x-18)<2.1 or absf(p.x+21)<2.1) and p.z>-14 and p.z<16: continue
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
	for p in [Vector3(-5.3,0,29),Vector3(6.6,0,27.5),Vector3(-7.3,0,17),Vector3(7,0,12.5)]:
		palm(p,rng.randf_range(6.3,8.0))
	tower(Vector3(18,0,2))
	tower(Vector3(-21,0,-12))
	flush()

func tower(p: Vector3) -> void:
	a.towers.append(p)
	# Platform, low firing rests and an open stairwell on the positive Z side.
	block(p+Vector3.UP*5.91,Vector3(3.54,0.18,3.54),timber,true)
	block(p+Vector3.UP*8.34,Vector3(4.05,0.2,4.0),teal,true)
	block(p+Vector3(0,6.415,-1.62),Vector3(3.35,0.83,0.136),timber,true)
	block(p+Vector3(0,6.84,-1.62),Vector3(3.44,0.068,0.2),steel)
	for s in [-1,1]:
		for t in [-1,1]:
			block(p+Vector3(s*1.58,4.12,t*1.58),Vector3(0.188,8.24,0.188),timber,true)
			block(p+Vector3(s*1.58,3.0,0),Vector3(0.146,4.34,0.125),steel,false,Vector3(0.785*t,0,0))
			block(p+Vector3(s*1.58,1.05,t*1.58),Vector3(0.2,0.34,0.2),gold)
		block(p+Vector3(s*1.62,6.415,0),Vector3(0.136,0.83,3.35),timber,true)
		block(p+Vector3(s*1.62,6.84,0),Vector3(0.2,0.068,3.44),steel)
		block(p+Vector3(s*1.42,6.415,1.62),Vector3(0.65,0.83,0.14),timber,true)
		block(p+Vector3(0,8.19,s*1.76),Vector3(3.75,0.12,0.15),steel)
	# Use a continuous collision surface beneath the individual treads.
	var angle=atan(6.015/10.4)
	var center=p+Vector3(0,3.0075,6.95)
	var normal=Basis(Vector3.RIGHT,angle)*Vector3.UP
	var length=Vector3(0,6.015,10.4).length()
	block(center-normal*0.095,Vector3(2.12,0.19,length),steel,true,Vector3(angle,0,0))
	for j in range(32):
		var fraction=(j+0.5)/32.0
		var point=p+Vector3(0,6.015*(1.0-fraction),1.75+10.4*fraction)
		block(point,Vector3(2.06,0.107,0.346),timber)
		if j%4==0:
			for s in [-1,1]:
				block(point+Vector3(s*1.024,0.4,0),Vector3(0.083,0.91,0.083),steel)
		if j%8==0: block(point+Vector3(0,0.028,0.154),Vector3(1.95,0.062,0.059),gold)
	for s in [-1,1]:
		block(center+Vector3(s*1.04,0.83,0),Vector3(0.094,0.112,length),gold,true,Vector3(angle,0,0))
		block(center+Vector3(s*1.04,0.34,0),Vector3(0.074,0.083,length),steel,true,Vector3(angle,0,0))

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
		for j in range(5):
			var base=Vector3(x+visual_rng.randf_range(-0.15,1.6)*s,0,z+visual_rng.randf_range(-0.5,0.5))
			var amount=visual_rng.randf_range(0.38,1.42)
			place(tuft,moss if j%2==0 else lime,base,Vector3.ONE*amount,Vector3(0,z+j,0))
		if i%6==0 or i in [3,5,11]:
			var center=Vector3(x+s*0.42,0.46,z)
			for k in range(5):
				var angle=k*TAU/5.0
				place(boulder,scarlet if i%12==0 or i%2 else flower,center+Vector3(cos(angle),0,sin(angle))*0.103,Vector3(0.174,0.095,0.17))
			place(boulder,gold,center+Vector3.UP*0.04,Vector3(0.08,0.062,0.08))
			place(tuft,jade,Vector3(center.x,0,z),Vector3.ONE*1.3)
		if i%4==0:
			place(boulder,basalt,Vector3(x,0,z),Vector3(size*0.68,size*0.18,size*0.55))
		else: fan(Vector3(x,0,z),size,5,true)
	for i in range(560):
		var pos=Vector3(visual_rng.randf_range(-39,25),0,visual_rng.randf_range(-40,40))
		if absf(pos.x)<2.9 or absf(pos.z+11)<2.6: continue
		place(tuft,moss if i%2 else lime,pos,Vector3.ONE*visual_rng.randf_range(0.9,2.8),Vector3(0,i,0))
	for i in range(124):
		var p=Vector3(visual_rng.randf_range(-52,39),0,visual_rng.randf_range(44,59)*(-1 if i%2 else 1))
		if i%3==0: p=Vector3(visual_rng.randf_range(-58,-44),0,visual_rng.randf_range(-47,47))
		var h=visual_rng.randf_range(5.5,15)
		place(trunk,timber,p+Vector3.UP*h/2,Vector3(1.85,h,1.85))
		if i%3==0: fan(p+Vector3.UP*h,4.5,8,false)
		else:
			for j in range(4):
				var crown=p+Vector3(1.6*cos(j*2.7),h-1+j*0.48,1.6*sin(j*2.7))
				place(boulder,moss if (i+j)%5==0 else jade,crown,Vector3(5,3.2,4.7))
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
		place(frond if understory else palm_leaf,[jade,moss,lime][i%3],p,Vector3(size,size,size),Vector3(0,angle,rise))

func palm(p: Vector3,h: float) -> void:
	place(trunk,bark,p+Vector3.UP*h/2,Vector3(1.34,h,1.34))
	for j in range(int(h/0.32)):
		var width=0.27-j*0.006
		place(trunk,timber,p+Vector3.UP*(j*0.32+0.12),Vector3(width*5.6,0.07,width*5.6))
	var body=StaticBody3D.new()
	var hit=CollisionShape3D.new()
	hit.shape=CylinderShape3D.new()
	hit.shape.height=h
	hit.shape.radius=0.18
	body.add_child(hit)
	body.position=p+Vector3.UP*h/2
	a.terrain.add_child(body)
	fan(p+Vector3.UP*h,h*0.53,13,false)
	fan(p,1.4,7,true)

func crate(p: Vector3,h: float) -> void:
	block(p+Vector3.UP*h/2,Vector3(h,h,h),timber,true)
	for side in [-1,1]:
		for top in [0.07,h-0.07]:
			block(p+Vector3(0,top,side*h/2),Vector3(h,0.105,0.09),timber)
		block(p+Vector3(0,h*0.5,side*(h*0.5+0.021)),Vector3(0.104,h*1.11,0.061),timber,false,Vector3(0,0,0.64))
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
