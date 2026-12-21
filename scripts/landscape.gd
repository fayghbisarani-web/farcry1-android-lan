extends RefCounted
const DIRT=preload("res://textures/dirt.webp")
const GRASS=preload("res://textures/grass.webp")
const WOOD=preload("res://textures/planks.webp")
const ROCK=preload("res://textures/rock.webp")
static var clouds: Texture2D

static func texture(mat: StandardMaterial3D,image: Texture2D,tiling: float,tint:=Color.WHITE) -> void:
	mat.albedo_texture=image
	mat.albedo_color=tint
	mat.uv1_triplanar=true
	mat.uv1_world_triplanar=true
	mat.uv1_scale=Vector3.ONE*tiling
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness=0.89

static func ground() -> ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://textures/ground.gdshader")
	mat.set_shader_parameter("grass",GRASS)
	mat.set_shader_parameter("dirt",DIRT)
	return mat

static func ocean() -> ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://textures/water.gdshader")
	return mat

static func sky() -> ShaderMaterial:
	if not clouds:
		var noise=FastNoiseLite.new()
		noise.frequency=0.018
		noise.fractal_octaves=6
		noise.seed=1326
		var img=noise.get_seamless_image(384,384)
		img.generate_mipmaps()
		clouds=ImageTexture.create_from_image(img)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://textures/sky.gdshader")
	mat.set_shader_parameter("cloud_noise",clouds)
	return mat

static func mountains(parent: Node3D) -> void:
	var noise=FastNoiseLite.new()
	noise.frequency=0.028
	noise.fractal_octaves=5
	noise.seed=395
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=204
	var rings=13
	for j in range(rings):
		for i in range(count):
			var angle=TAU*i/count
			var axis=Vector3(cos(angle),0,sin(angle))
			var d=74+j*6.8
			var ridge=pow(sin(j*PI/(rings-1)),1.6)
			var n=noise.get_noise_2d(axis.x*d,axis.z*d)
			var high=32+noise.get_noise_2d(axis.x*64,axis.z*64)*21+n*19
			var y=-3+ridge*high+absf(n)*7
			var c=Color("#354b37").lerp(Color("#75837b"),clampf(n*1.6+ridge-0.58,0.0,1.0))
			surface.set_color(c)
			surface.add_vertex(axis*d+Vector3.UP*y)
	for j in range(rings-1):
		for i in range(count):
			var a=j*count+i
			var b=j*count+(i+1)%count
			for idx in [a,a+count,b,b,a+count,b+count]: surface.add_index(idx)
	surface.generate_normals()
	var node=MeshInstance3D.new()
	node.mesh=surface.commit()
	var mat=StandardMaterial3D.new()
	texture(mat,ROCK,0.087,Color(1.68,1.66,1.5))
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=mat
	parent.add_child(node)

static func palm_leaf() -> ArrayMesh:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(17):
		var u=i/17.0
		var v=(i+1)/17.0
		var a=Vector3(u,0.86*u-1.10*u*u,0)
		var b=Vector3(v,0.86*v-1.10*v*v,0)
		var rib=Vector3(0,0,0.012*(1.0-u)+0.003)
		for point in [a-rib,a+rib,b+rib,a-rib,b+rib,b-rib]: st.add_vertex(point)
		for s in [-1,1]:
			var length=0.07+0.096*sin(PI*u)
			var end=a+Vector3(0.07,-0.072-0.022*sin(i*1.6),s*length)
			var verts=[a,b,end,end,b,end+Vector3(0.019,-0.012,s*0.012)]
			if s<0: verts.reverse()
			for point in verts: st.add_vertex(point)
	st.generate_normals()
	return st.commit()

static func tuft() -> ArrayMesh:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(13):
		var a=i*2.3999
		var dir=Vector3(cos(a),0,sin(a))
		var p=dir*0.025*i
		var across=dir.cross(Vector3.UP)*0.025
		var top=p+dir*(0.14+0.08*cos(a*3))+Vector3.UP*(0.31+sin(7*a)*0.13)
		for point in [p-across,p+across,top]: st.add_vertex(point)
	st.generate_normals()
	return st.commit()
