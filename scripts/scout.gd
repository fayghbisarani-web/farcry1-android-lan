extends "res://scripts/equipment.gd"
## Curved, independent front and rear panels. Each portrait supplies face,
## fabric and vest texels, never a flat sprite attached to a character.
const CX=[203,197,194,198,201,200,201,194]
const SKIN=[Color("#ae7250"),Color("#9b654c"),Color("#815038"),Color("#bc835f"),Color("#ae7854"),Color("#b77c54"),Color("#d19b79"),Color("#946044")]
const SCARF=[Color("#a1947f"),Color("#b05221"),Color("#46532d"),Color("#ad8e67"),Color("#71849d"),Color("#82293a"),Color("#216163"),Color("#513749")]
var actor:=0
var kit:=0
var dye:=0
var hat_dye:=0
var team_color: Color
var cloth: Color
var vest: Color
var leather: Color
var cap: Color
var scarf: Color
var skin: Color

func assign(id: int,style: int,band: Color) -> void:
	var guard=id==Profiles.GUARD
	actor=3 if guard else id
	kit=3 if guard else ((style>>3)&7)
	dye=4 if guard else (style&7)
	hat_dye=6 if guard else style>>6
	team_color=band
	cloth=Color("#7b4435") if guard else Profiles.cloth(id,style)
	vest=Color("#493932") if guard else Profiles.ARMOR[actor]
	leather=Profiles.BELT[actor]
	cap=Profiles.CAPS[kit] if hat_dye==0 else Profiles.DYES[hat_dye]
	scarf=SCARF[actor]
	skin=SKIN[actor]

func atlas_uv(slot: int,x: float,y: float) -> Vector2:
	return Vector2((slot%4)*384+clampf(x,3,381),(slot/4)*512+clampf(y,3,509))/Vector2(1536,1024)

# Ring rows run from bottom to top. Height, half-width, depth, atlas scanline,
# atlas half-width, optional Z and X offsets. The rear uses separate cloth.
func shell(rows: Array,tint: Color,slot: int=-1,amount:=1.0,segments:=12,face:=false) -> void:
	for half in range(2):
		var first=vertices.size()
		for v in range(rows.size()):
			var r=rows[v]
			var front=rows[maxi(0,v-1)]
			var next=rows[mini(rows.size()-1,v+1)]
			var slope=(next[1]+next[2]-front[1]-front[2])*0.5/maxf(0.001,next[0]-front[0])
			for j in range(segments+1):
				var angle=PI*(float(j)/segments-0.5+half)
				var x=sin(angle)
				var f=cos(angle)
				var z=(r[5] if r.size()>5 else 0.0)-f*r[2]
				if face and f>0:
					z-=0.018*pow(f,18.0)*exp(-pow((r[0]-0.402)*43.0,2.0))
				var p=Vector3(x*r[1]+(r[6] if r.size()>6 else 0.0),r[0],z)
				var norm=Vector3(x,-slope,-f).normalized()
				if half==0 and slot>=0:
					var coord=atlas_uv(slot,CX[slot]-x*r[4],r[3])
					point(p,norm,Color(tint,amount),coord)
				else:
					point(p,norm,tint)
				if j>0 and v>0:
					var i=first+v*(segments+1)+j
					indices.append_array(PackedInt32Array([i-segments-2,i-segments-1,i-1,i-1,i-segments-1,i]))

func head() -> void:
	# The jaw, cheek, brow and nose are modelled below the separate headgear.
	cylinder(Vector3(0,0.275,0),0.081,0.16,skin,Vector3.ZERO)
	shell([[0.306,0.04,0.049,162,22,-0.043],[0.33,0.070,0.081,151,35,-0.027],
		[0.373,0.087,0.096,131,44,-0.02],[0.402,0.092,0.105,111,49,-0.018],
		[0.425,0.098,0.107,100,52,-0.013],[0.45,0.096,0.107,85,54,-0.009],
		[0.47,0.097,0.106,74,55,-0.005],[0.496,0.098,0.114,59,55],
		[0.545,0.088,0.111,47,51],[0.57,0.072,0.085,39,38],[0.593,0.009,0.01,29,9]],Color("#33261f"),actor,1,16,true)
	for s in [-1,1]:
		oval(Vector3(0.095*s,0.415,-0.006),Vector3(0.026,0.066,0.038),skin)
		if actor in [0,3,5]:
			oval(Vector3(s*0.11,0.432,0.003),Vector3(0.036,0.091,0.072),RUBBER)
			oval(Vector3(s*0.126,0.432,0.003),Vector3(0.016,0.062,0.047),vest)
	# Scarf folds, different per outfit. A wider lower layer drapes over the collar.
	var hem=[0.119,0.084,0.126,0.123,0.112,0.081,0.096,0.102][actor]
	var spread=0.211 if actor in [2,4,7] else 0.176
	shell([[hem,0.08,0.063,258,55,-0.112,0.043],[hem+0.035,spread*0.82,0.095,232,93,-0.074,0.02],
		[0.195,spread,0.154,208,106,-0.026],[0.213,spread*0.93,0.15,201,101,-0.031],
		[0.244,spread*0.94,0.17,192,84,-0.016],[0.267,0.143,0.146,188,76,-0.015],
		[0.289,0.134,0.129,181,68,-0.008],[0.306,0.113,0.099,177,58,-0.006],[0.312,0.083,0.076,175,46,-0.003]],scarf,actor)
	for j in range(3):
		oval(Vector3(0.112-j*0.012,hem+0.006,-0.159-j*0.006),Vector3(0.012,0.095-0.012*j,0.014),scarf.lightened(j*0.08),Vector3(0,0,-7))
	var pigment=1.0 if hat_dye==0 else 0.09
	match kit:
		0:
			shell([[0.489,0.10,0.115,62,53],[0.513,0.134,0.126,54,60,0,0.023],[0.547,0.133,0.129,39,59,0.005,0.022],[0.583,0.111,0.113,19,46,0.009,0.006],[0.599,0.066,0.069,9,23,0.006,-0.01],[0.60,0.001,0.001,9,1]],cap,0,pigment)
			cylinder(Vector3(0,0.495,0),0.121,0.014,BLACK,Vector3.ZERO)
			oval(Vector3(0.108,0.502,0.012),Vector3(0.107,0.107,0.217),cap,Vector3(0,0,-24))
		1:
			oval(Vector3(0,0.49,-0.013),Vector3(0.406,0.023,0.383),cap,Vector3(-4,0,3))
			shell([[0.49,0.125,0.129,58,57],[0.53,0.113,0.122,38,55],[0.588,0.095,0.107,14,45],[0.594,0.001,0.001,12,1]],cap,1,pigment)
			cylinder(Vector3(0,0.522,0),0.124,0.018,Color("#322418"),Vector3.ZERO)
		2:
			oval(Vector3(0,0.43,0.074),Vector3(0.335,0.433,0.266),cap)
			for s in [-1,1]:
				oval(Vector3(s*0.13,0.419,0.015),Vector3(0.096,0.333,0.27),cap,Vector3(0,0,s*16))
			shell([[0.481,0.145,0.148,67,65],[0.522,0.147,0.165,48,59],[0.594,0.083,0.093,14,28],[0.636,0.003,0.004,6,1]],cap,2,pigment)
		3:
			shell([[0.486,0.136,0.145,67,63],[0.53,0.136,0.144,49,64],[0.579,0.112,0.128,23,48],[0.609,0.063,0.068,11,30],[0.616,0.002,0.002,10,1]],cap,3,pigment)
			for s in [-1,1]:
				cylinder(Vector3(s*0.036,0.571,-0.122),0.031,0.108,BLACK,Vector3(38,0,0))
				cylinder(Vector3(s*0.036,0.536,-0.167),0.024,0.014,EDGE)
				cylinder(Vector3(s*0.036,0.536,-0.175),0.018,0.006,Color("#112d38"))
				oval(Vector3(s*0.124,0.45,0.01),Vector3(0.044,0.132,0.108),cap)
		4:
			for s in [-1,1]:
				oval(Vector3(0.12*s,0.404,0.028),Vector3(0.099,0.289,0.195),cap,Vector3(0,0,s*11))
			shell([[0.481,0.139,0.134,67,63],[0.519,0.157,0.152,45,69],[0.572,0.143,0.144,25,56],[0.608,0.11,0.11,10,44],[0.616,0.002,0.002,7,1]],cap,4,pigment)
		5:
			shell([[0.48,0.108,0.123,62,53],[0.535,0.126,0.131,36,57],[0.584,0.092,0.109,17,45],[0.606,0.045,0.055,9,25],[0.61,0.002,0.002,7,2]],cap,5,pigment)
			cylinder(Vector3(0,0.497,0),0.122,0.034,cap,Vector3.ZERO)
			for j in range(28):
				var a=j*TAU/28
				cylinder(Vector3(0.121*sin(a),0.497,0.121*cos(a)),0.003,0.034,cap.lightened(0.08),Vector3.ZERO)
		6:
			shell([[0.484,0.11,0.121,63,54],[0.554,0.11,0.123,40,56],[0.592,0.075,0.087,15,35],[0.601,0.002,0.002,12,1]],cap,6,pigment)
			oval(Vector3(0,0.489,-0.104),Vector3(0.237,0.018,0.205),cap,Vector3(-6,0,0))
			oval(Vector3(0,0.43,0.128),Vector3(0.116,0.242,0.105),Color("#30231d"),Vector3(-27,0,0))
		7:
			shell([[0.475,0.113,0.119,74,55],[0.498,0.144,0.151,62,70],[0.541,0.156,0.153,41,69],[0.562,0.14,0.157,30,62],[0.611,0.103,0.105,13,42],[0.622,0.002,0.002,8,1]],cap,7,pigment)
			cylinder(Vector3(0,0.544,0),0.157,0.009,GILT,Vector3(6,0,17))

func torso() -> void:
	# Front plate, radio harness, tailored waist and raised pouches.
	shell([[-0.371,0.147,0.121,502,97],[-0.313,0.194,0.144,459,108],[-0.253,0.174,0.136,426,94],[-0.201,0.183,0.147,403,96],[-0.095,0.198,0.147,340,104],[0.081,0.222,0.153,240,110],[0.15,0.234,0.126,205,113],[0.20,0.153,0.091,184,78],[0.24,0.087,0.077,169,42]],cloth,actor,1 if dye==0 else 0.18)
	shell([[-0.212,0.175,0.155,423,96],[-0.173,0.193,0.181,398,99],[-0.082,0.197,0.19,342,99],[0.047,0.204,0.18,260,103],[0.11,0.206,0.154,225,108],[0.167,0.191,0.125,194,102]],vest,actor)
	var centers=[[-0.096,0.0,0.096],[-0.122,0.125],[-0.099,0.0,0.093],[-0.115,-0.037,0.039,0.117],[-0.095,0.0,0.095],[-0.12,0.0,0.115],[-0.094,0.087],[-0.102,0,0.102]][actor]
	for x in centers:
		var r=0.079 if actor==6 else (0.055 if actor in [1,5] else (0.036 if actor==3 else 0.046))
		var center=Vector3(x,-0.098,-0.173+absf(x)*0.204)
		var angle=Vector3(0,-x*110,0)
		var start=vertices.size()
		slab(center,Vector3(2*r,0.173,0.086),leather,angle,0.29)
		slab(center+Vector3(0,0.047,-0.045),Vector3(r*2.003,0.069,0.019),leather,angle,0.28)
		for j in range(start,vertices.size()):
			var pt=vertices[j]
			if normals[j].z<0.34:
				texels[j]=atlas_uv(actor,CX[actor]-pt.x*508,354-(pt.y+0.103)*534)
				colors[j]=Color.WHITE
		if actor!=6:
			slab(center+Vector3(0,0.002,-0.059),Vector3(0.024,0.037,0.01),vest,angle)
			slab(center+Vector3(0,-0.002,-0.066),Vector3(0.015,0.008,0.008),BRASS if actor==7 else leather,angle)
	# Lower torso, flanking pouches and small three-dimensional fasteners.
	cylinder(Vector3(0,-0.261,0),0.151,0.064,BLACK,Vector3.ZERO)
	slab(Vector3(0,-0.265,-0.148),Vector3(0.086,0.062,0.021),GILT if actor in [1,7] else EDGE)
	slab(Vector3(0,-0.265,-0.161),Vector3(0.062,0.035,0.011),vest)
	slab(Vector3(0,0,0.156),Vector3(0.324,0.39,0.138),vest,Vector3.ZERO,0.55)
	slab(Vector3(0,-0.02,0.214),Vector3(0.27,0.26,0.072),leather,Vector3.ZERO,0.52)
	slab(Vector3(0,0.093,0.254),Vector3(0.254,0.05,0.014),team_color)
	for s in [-1,1]:
		slab(Vector3(s*0.177,-0.208,0.008),Vector3(0.082,0.145,0.15),leather,Vector3.ZERO,0.47)
		slab(Vector3(s*0.21,-0.172,0.008),Vector3(0.034,0.07,0.153),vest)
		for j in range(4):
			slab(Vector3(s*0.067,0.038-0.044*j,0.254),Vector3(0.124,0.02,0.015),vest)
		slab(Vector3(s*0.086,-0.029,0.26),Vector3(0.031,0.294,0.021),cloth.darkened(0.33))
		slab(Vector3(s*0.086,-0.043,0.27),Vector3(0.043,0.061,0.014),RUBBER)
		slab(Vector3(s*0.086,-0.039,0.278),Vector3(0.02,0.032,0.008),EDGE)
		slab(Vector3(s*0.168,0.092,-0.112),Vector3(0.056,0.208,0.061),leather,Vector3(7,0,-s*9),0.45)
		slab(Vector3(s*0.169,0.067,-0.146),Vector3(0.064,0.041,0.018),RUBBER)
	var radio=Vector3(-0.179,0.113,-0.147)
	slab(radio,Vector3(0.069,0.126,0.054),BLACK,Vector3(10,0,-8))
	slab(radio+Vector3(0,0.013,-0.031),Vector3(0.05,0.021,0.01),team_color)
	for j in range(4): slab(radio+Vector3(0,-0.009-j*0.009,-0.026),Vector3(0.043,0.004,0.007),EDGE)
	cylinder(radio+Vector3(-0.013,0.136,0.008),0.006,0.19,BLACK,Vector3(0,0,8))
	if actor==1:
		slab(Vector3(-0.026,0.022,-0.203),Vector3(0.053,0.402,0.024),Color("#463128"),Vector3(0,0,52))
	if actor in [2,7,4]:
		for s in [-1,1]:
			for j in range(9):
				var dx=j%3
				var dy=j/3
				var q=Vector3(s*(0.188+0.038*dx+0.013*dy),0.2-0.04*dy,-0.073+0.036*dx)
				var c=[GILT,BRASS,Color("#845322")][(j+1)%3] if actor==7 else scarf.lightened((j%4)*0.08)
				oval(q,Vector3(0.052,0.143,0.049),c,Vector3(18,0,37*s))
	if actor==2: slab(Vector3(0,-0.058,0.19),Vector3(0.45,0.57,0.09),cloth,Vector3(12,0,0),0.55)

func arm(s: int) -> void:
	var shoulder=Vector3(s*0.239,0.108,-0.013)
	var elbow=Vector3(s*0.268,-0.138,-0.172)
	var wrist=Vector3(0.105,0.025,-0.348) if s>0 else Vector3(0.058,0.049,-0.63)
	var bearing=Basis.looking_at((elbow-shoulder).normalized())
	var rotation=bearing.get_euler()*180/PI
	var ring=(bearing*Basis(Vector3.RIGHT,PI/2)).get_euler()*180/PI
	oval(shoulder,Vector3(0.19,0.212,0.206),cloth)
	oval(shoulder.lerp(elbow,0.49),Vector3(0.168,0.18,0.39),cloth,rotation)
	for i in range(5):
		var pos=shoulder.lerp(elbow,0.39+i*0.138)
		cylinder(pos,0.086-0.002*i,0.033,cloth.lightened(0.02*(i%3)),ring+Vector3(7*sin(i),0,0))
	cylinder(shoulder.lerp(elbow,0.36),0.094,0.061,team_color,ring)
	cylinder(shoulder.lerp(elbow,0.83),0.089,0.049,cloth.darkened(0.16),ring)
	var fabric=skin if actor in [0,1,3,5,6] else cloth
	oval(elbow,Vector3(0.142,0.145,0.139),fabric)
	oval(elbow+Vector3(0.031*s,-0.019,0.004),Vector3(0.112,0.14,0.147),cloth.darkened(0.28),rotation)
	oval(elbow+Vector3(0.049*s,-0.022,0.014),Vector3(0.091,0.098,0.113),RUBBER,rotation)
	var forearm=wrist-elbow
	var basis=Basis.looking_at(forearm.normalized())
	var axis=(basis*Basis(Vector3.RIGHT,PI/2)).get_euler()*180/PI
	var pose=basis.get_euler()*180/PI
	cylinder(elbow.lerp(wrist,0.48),0.043,forearm.length()*0.91,fabric,axis,1.37)
	oval(elbow.lerp(wrist,0.313),Vector3(0.13,0.137,forearm.length()*0.7),fabric,pose)
	oval(elbow.lerp(wrist,0.483)+basis.y*0.019,Vector3(0.094,0.083,forearm.length()*0.59),fabric.lightened(0.026),pose)
	cylinder(wrist.lerp(elbow,0.17),0.058,forearm.length()*0.29,RUBBER,axis,1.08)
	for u in [0.07,0.24,0.29]:
		cylinder(wrist.lerp(elbow,u),0.061+0.012*u,0.012,leather if u<0.25 else BLACK,axis)
	var strap=wrist.lerp(elbow,0.18)-basis.x*s*0.05
	slab(strap,Vector3(0.034,0.071,0.08),leather,pose,0.48)
	slab(strap-basis.x*s*0.015,Vector3(0.013,0.042,0.052),RUBBER,pose)
	oval(wrist,Vector3(0.112,0.114,0.14),BLACK)
	for pad in range(3):
		oval(wrist+Vector3(0.045*s,0.028-pad*0.026,-0.008),Vector3(0.024,0.026,0.051),leather)
	for j in range(4):
		oval(wrist+Vector3(s*0.01,0.037-j*0.022,-0.049),Vector3(0.085,0.023,0.045),GLOVE)

func body() -> void:
	torso()
	head()
	for s in [-1,1]: arm(s)

func legs(side: int,lower: bool) -> void:
	var band=cloth.darkened(0.33)
	if not lower:
		shell([[-0.413,0.077,0.08,0,0],[-0.35,0.091,0.102,0,0],[-0.32,0.089,0.084,0,0],
			[-0.29,0.104,0.113,0,0],[-0.272,0.097,0.095,0,0],[-0.21,0.104,0.113,0,0],
			[-0.085,0.112,0.13,0,0],[0.006,0.112,0.137,0,0],[0.085,0.088,0.104,0,0],[0.115,0.009,0.009,0,0]],cloth,-1,1,7)
		for y in [-0.105,-0.254]: cylinder(Vector3(0,y,0),0.111,0.033,band,Vector3.ZERO)
		slab(Vector3(0.091*side,-0.162,-0.009),Vector3(0.091,0.169,0.158),band,Vector3.ZERO,0.55)
		slab(Vector3(0.118*side,-0.131,-0.013),Vector3(0.054,0.065,0.164),cloth)
		slab(Vector3(0.139*side,-0.174,-0.007),Vector3(0.015,0.065,0.027),leather)
	else:
		shell([[-0.313,0.064,0.061,0,0],[-0.228,0.083,0.085,0,0],[-0.204,0.096,0.09,0,0],[-0.184,0.077,0.079,0,0],
			[-0.163,0.092,0.107,0,0,0.015],[-0.135,0.081,0.099,0,0,0.016],[-0.089,0.1,0.108,0,0],[-0.043,0.086,0.089,0,0],[0.053,0.089,0.092,0,0]],cloth,-1,1,7)
		oval(Vector3(0,-0.017,0),Vector3(0.191,0.201,0.187),cloth)
		oval(Vector3(0,-0.011,-0.071),Vector3(0.158,0.174,0.082),band)
		slab(Vector3(0,-0.01,-0.106),Vector3(0.118,0.131,0.035),RUBBER,Vector3.ZERO,0.64)
		for i in range(3): slab(Vector3(0,-0.026-i*0.016,-0.126),Vector3(0.074,0.005,0.008),EDGE)
		cylinder(Vector3(0,-0.283,0.006),0.086,0.188,RUBBER,Vector3.ZERO)
		oval(Vector3(0,-0.347,-0.044),Vector3(0.168,0.123,0.287),GLOVE)
		slab(Vector3(0,-0.398,-0.044),Vector3(0.164,0.042,0.268),INK)
		for i in range(5):
			slab(Vector3(0,-0.225-i*0.023,-0.081),Vector3(0.092,0.007,0.019),leather,Vector3(0,0,(-1 if i%2 else 1)*10))
