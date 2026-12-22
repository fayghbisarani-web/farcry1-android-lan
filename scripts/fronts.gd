extends "res://scripts/relay.gd"
## Separate jungle ruins and port. Shared instancing keeps decorative meshes batched.
const A=preload("res://scripts/armory.gd")
var granite=V.material(Color("#897e6a"))
var clay=V.material(Color("#ad4b2d"))
var navy=V.material(Color("#244668"))
var deep=V.material(Color("#35452c"))
var jungle:=false

func build(arena) -> void:
	prepare(arena)
	jungle=not a.coast
	var e=float(a.map_data.extent)
	Land.texture(granite,Land.ROCK,0.31,Color("#c4bfab"))
	Land.texture(clay,Land.WOOD,0.26,Color("#e56c39"))
	Land.texture(navy,Land.ROCK,0.32,Color("#5390ad"))
	Land.texture(deep,Land.GRASS,0.28,Color("#82966c"))
	var soil=Land.ground()
	soil.set_shader_parameter("region",1 if jungle else 2)
	a.box_at(Vector3(0,-0.52,0),Vector3(e*2,1.04,e*2),soil,true)
	for side in [-1,1]:
		block(Vector3(e*side,1.3,0),Vector3(1,2.6,e*2),basalt,true)
	if jungle: block(Vector3(0,1.3,e),Vector3(e*2,2.6,1),basalt,true)
	block(Vector3(0,1.3,-e),Vector3(e*2,2.6,1),basalt,true)
	tower(Vector3(-23,0,-6))
	tower(Vector3(23,0,-6))
	if jungle: ruins()
	else: port()
	plant(e)
	flush()

func ruins() -> void:
	# Two stepped gates frame the avenue. Broken side walls form flanking routes.
	for s in [-1,1]:
		for z in [-22,22]:
			var p=Vector3(s*4.55,0,z)
			for j in range(6):
				var width=1.69-j*0.08
				block(p+Vector3(0,0.45+j*0.9,0),Vector3(width,0.89,width),granite,true)
				block(p+Vector3(0,0.858+j*0.9,0),Vector3(width+0.12,0.088,width+0.12),deep)
			for facing in [-1,1]:
				block(p+Vector3(0,3.65,0.87*facing),Vector3(1.0,3.7,0.08),clay)
				for edge in [-1,1]:
					block(p+Vector3(0.43*edge,3.65,0.92*facing),Vector3(0.042,3.71,0.05),gold)
					block(p+Vector3(0.187*edge,2.72,0.93*facing),Vector3(0.12,0.58,0.05),gold,false,Vector3(0,0,-0.76*edge))
				block(p+Vector3(0,4.13,0.95*facing),Vector3(0.61,0.61,0.12),gold,false,Vector3(0,0,0.77))
				block(p+Vector3(0,4.13,1.02*facing),Vector3(0.39,0.39,0.05),clay,false,Vector3(0,0,0.77))
			fan(p+Vector3.UP*5.8,1.6,9,true)
		for t in [-1,1]:
			var plaza=Vector3(11*s,0,10*t)
			for j in range(4):
				var q=plaza+Vector3((j-1)*1.61*s,0,0)
				var rows=[3,2,1,3][j]
				for k in range(rows):
					block(q+Vector3(0,0.412+k*0.815,0),Vector3(1.59,0.807,1.35),granite,true)
				block(q+Vector3.UP*(rows*0.816),Vector3(1.56,0.165,1.37),deep)
				if j%2==0: fan(q+Vector3.UP*(rows*0.82),1.12,8,true)
			crate(Vector3(s*8,0,t*4.7),1.4)
			for j in range(3):
				var step=Vector3(s*(28+j*1.35),0,t*15)
				block(step+Vector3.UP*(0.39+j*0.39),Vector3(1.4,0.78+j*0.78,8),granite,true)
			grove(Vector3(7*s,0,16*t),8.4)
			grove(Vector3(16*s,0,5*t),9.2)
			palm(Vector3(9*s,0,21*t),7.2)
			var hut=Vector3(s*10,0,t*29)
			for k in [-1,1]:
				block(hut+Vector3(0,1.34,k*2),Vector3(6,2.68,0.27),timber,true)
				block(hut+Vector3(0,3.18,k*1.18),Vector3(6.7,0.2,2.9),deep,true,Vector3(k*0.38,0,0))
	for z in [-22,22]:
		block(Vector3(0,5.55,z),Vector3(11.73,0.64,1.95),granite,true)
		block(Vector3(0,5.98,z),Vector3(12.1,0.29,2.35),deep)
		for j in range(12):
			var len=rng.randf_range(0.3,1.54)
			block(Vector3(j-5.5,6.0-len/2,z+1.06),Vector3(0.113,len,0.09),moss)
		for k in [-1,1]:
			place(boulder,gold,Vector3(0,5.54,z+k),Vector3(0.79,0.83,0.14))
	for i in range(94):
		var angle=i*TAU/94
		var point=Vector3(cos(angle),0,sin(angle))*rng.randf_range(54,63)
		grove(point,rng.randf_range(8.5,17.0),false)

func grove(p: Vector3,h: float,solid:=true) -> void:
	place(trunk,bark,p+Vector3.UP*h/2,Vector3(2.1,h,2.1))
	if solid: block(p+Vector3.UP*h/2,Vector3(0.37,h,0.37),bark,true)
	for j in range(5):
		var angle=j*2.39
		var dir=Vector3(cos(angle),0,sin(angle))
		var crown=p+dir*(1.4+sin(angle))+Vector3.UP*(h-1+j*0.41)
		place(boulder,deep if j%2 else jade,crown,Vector3(5.3,3.1,5.4))
		if solid:
			place(trunk,bark,p+Vector3.UP*(h-2.2)+dir*0.77,Vector3(0.82,3.0,0.82),Vector3(0,-angle,-0.71))
			place(trunk,bark,p+dir*0.49+Vector3.UP*0.49,Vector3(0.92,1.65,0.92),Vector3(0,-angle,0.79))
			fan(crown-Vector3.UP*0.8,2.15,5,false)
	if solid: fan(p,1.47,7,true)

func port() -> void:
	block(Vector3(0,-0.42,0),Vector3(540,0.08,540),Land.ocean())
	for s in [-1,1]:
		for j in range(3):
			var p=Vector3(s*(8.9+j*2.3),0,(j-1)*8)
			cargo(p,navy if (j==1)==(s==1) else clay)
			if j==1: cargo(p+Vector3.UP*2.44,teal)
			crate(p+Vector3(s*2.3,0,2.84),1.37)
		palm(Vector3(s*6.4,0,14.4),7.3)
		palm(Vector3(s*7.7,0,-18.5),6.1)
		palm(Vector3(s*17.6,0,-7.2),8.6)
		# Jetty, warehouse and tall striped harbor crane.
		var dock=Vector3(s*11,0,34)
		for j in range(31):
			block(dock+Vector3(0,0.055,(j-15)*0.68),Vector3(5.7,0.09,0.65),timber)
		for j in range(6):
			for side in [-1,1]:
				block(dock+Vector3(side*2.76,0.54,j*3.7-9.14),Vector3(0.23,1.13,0.23),bark,true)
		crate(dock+Vector3(0,0,0),1.57)
		var dockhouse=Vector3(s*14,0,23)
		for t in [-1,1]:
			block(dockhouse+Vector3(0,1.52,t*2.6),Vector3(6.0,3.04,0.2),teal,true)
			block(dockhouse+Vector3(0,3.63,t*1.45),Vector3(6.53,0.19,3.25),navy,true,Vector3(0.34*t,0,0))
		var p=Vector3(s*25,0,28)
		for t in [-1,1]:
			block(p+Vector3(t*1.78,5,0),Vector3(0.46,10.6,0.53),gold,true)
			for j in range(4):
				block(p+Vector3(0,1.35+2.55*j,0),Vector3(0.19,4.25,0.19),gold,false,Vector3(0,0,t*0.945))
		block(p+Vector3(-3.8*s,10.46,0),Vector3(14.68,0.67,1.2),gold)
		block(p+Vector3(s*1.5,11.38,0),Vector3(2.46,1.6,1.54),navy)
		block(p+Vector3(-9*s,8.0,0),Vector3(0.084,4.72,0.084),steel)
		block(p+Vector3(-9*s,5.7,0),Vector3(0.34,0.53,0.39),orange)
		for j in range(9): palm(Vector3(s*(6+j*4.3),0,40+rng.randf_range(-4,4)),rng.randf_range(4.3,8.2))
	# Offshore beacon and distant fishing boats.
	var pier=CylinderMesh.new()
	pier.radial_segments=16
	pier.height=1.0
	pier.top_radius=0.94
	pier.bottom_radius=1.0
	place(boulder,basalt,Vector3(3,-0.36,66),Vector3(12.4,2.15,10.6))
	for j in range(8):
		var w=2.83*pow(0.94,j)
		place(pier,ivory if j%2 else orange,Vector3(3,1.03+2.2*j,66),Vector3(w,2.22,w))
		if j>0: block(Vector3(3,1.03+2.2*j,66-w),Vector3(0.52,0.97,0.17),steel)
	place(pier,steel,Vector3(3,17.75,66),Vector3(2.94,0.5,2.94))
	place(pier,gold,Vector3(3,19.05,66),Vector3(1.43,2.22,1.43))
	for k in range(10):
		var angle=k*TAU/10
		var radial=Vector3(sin(angle),0,cos(angle))
		block(Vector3(3,19.05,66)+radial*1.41,Vector3(0.14,2.25,0.14),steel)
		block(Vector3(3,18.52,66)+radial*2.65,Vector3(0.088,1.03,0.088),steel)
	place(pier,steel,Vector3(3,19,66),Vector3(2.78,0.15,2.78))
	place(pier,orange,Vector3(3,20.33,66),Vector3(1.86,0.39,1.86))
	place(boulder,clay,Vector3(3,20.59,66),Vector3(3.4,1.93,3.4))
	block(Vector3(3,22,66),Vector3(0.14,2.58,0.14),steel)
	for x in [-18,17,37]:
		var boat=Vector3(x,0.1,61+sin(x)*7)
		block(boat,Vector3(7.7,1.09,2.8),clay)
		block(boat+Vector3(-0.7,1.19,0),Vector3(2.54,1.61,2.17),ivory)
		block(boat+Vector3(-0.7,1.55,-1.1),Vector3(1.97,0.52,0.1),navy)
		block(boat+Vector3(0,2.76,0),Vector3(0.09,5.6,0.1),steel)

func cargo(p: Vector3,paint: Material) -> void:
	block(p+Vector3.UP*1.22,Vector3(4.81,2.44,2.30),paint,true)
	for s in [-1,1]:
		for j in range(14):
			block(p+Vector3(-2.31+j*0.35,1.22,s*1.16),Vector3(0.069,2.39,0.083),paint)
		for j in [-1,1]: block(p+Vector3(s*2.43,1.22,j*0.78),Vector3(0.063,2.41,0.081),steel)
		block(p+Vector3(0,2.2,s*1.224),Vector3(1.39,0.18,0.04),ivory)
		block(p+Vector3(s*2.45,0.46,0),Vector3(0.06,0.25,1.97),gold)

func plant(e: float) -> void:
	for i in range(176 if jungle else 114):
		var p=Vector3(rng.randf_range(-e+4,e-4),0,rng.randf_range(-e+4,e-4))
		if a.near_spawn(p) or abs(p.x)<4 or abs(p.z)<3 or (abs(p.x)<29 and abs(p.z)<32): continue
		if not jungle and p.z>19: continue
		if i%2==0 and jungle: grove(p,rng.randf_range(5.3,10.6))
		else: palm(p,rng.randf_range(4.2,8.5))
	for i in range(1150):
		var p=Vector3(rng.randf_range(-e+1,e-1),0,rng.randf_range(-e+1,e-1))
		if abs(p.x)<2.1 or abs(p.z)<1.9 or abs(abs(p.x)-abs(p.z))<2.1: continue
		if abs(abs(p.x)-23)<2.1 and abs(p.z)<9: continue
		if not jungle and p.z>24: continue
		var r=rng.randf_range(0.36,1.08)
		if i%4==0: fan(p,r,5,true)
		else: place(tuft,moss if i%2 else lime,p,Vector3.ONE*r*1.5,Vector3(0,i,0))
		if i%9==0:
			place(boulder,basalt,p,Vector3(0.95,0.46,0.76)*r)
		if i%13==0:
			for j in range(4):
				place(boulder,scarlet if j else gold,p+Vector3(0.15*sin(j*2.4),0.29*r,0.15*cos(j*2.4)),Vector3(0.18,0.14,0.17))
			place(tuft,moss,p,Vector3.ONE*r)
