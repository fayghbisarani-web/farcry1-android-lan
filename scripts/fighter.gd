extends CharacterBody3D
## The host owns combat. The local guest predicts movement against static geometry.
var peer_id := 0
var team := 0
var outfit := 0
var colors:=0
var nickname:=""
var capsule: CollisionShape3D
var crouched:=false
var duck:=0.0
var eye_height: float:
	get: return 1.6-duck*0.56
var elapsed_death:=-1.0
var fall_mat: StandardMaterial3D
var previous_spawn:=-1
var ack:=0
var applied_ticks:=0
var reports:=0
var incoming:=0.0
var impulse:=0.0
var attack_flash: MeshInstance3D
var remote_speed:=Vector3.ZERO
var snapshot_age:=0.0
var history: Dictionary={}
var adjustment:=Vector3.ZERO
var title: Label3D
var health := 100
var drowned:=false
const Arms=preload("res://scripts/armory.gd")
const Models=preload("res://scripts/equipment.gd")
var inventory:=Arms.START
var weapon:=Arms.RIFLE
var magazines=Arms.SIZE.duplicate()
var ammo: int:
	get: return magazines[weapon]
	set(value): magazines[weapon]=value
var carried: Node3D
var local_view:=false
var switch_time:=0.0
var score := 0
var deaths := 0
var pitch := 0.0
var cooldown := 0.0
var reload_time := 0.0
var respawn_time := 0.0
var aim_yaw := 0.0
var input_move := Vector2.ZERO
var fire_pending:=false
var jump_pending:=false
var fire_held := false
var jump_held := false
var input_age := 0.0
var avatar: Node3D
var snapshot_position := Vector3.ZERO
var snapshot_yaw := 0.0
var snapshot_ready := false
var gait:=0.0
var last_step:=Vector3.ZERO
var swing:=0.0

func owns(index: int) -> bool:
	return (inventory & (1<<index))!=0

func show_weapon(index: int) -> void:
	weapon=index
	if local_view: return
	if is_instance_valid(carried):
		carried.hide()
		carried.queue_free()
	carried=Models.world_weapon(weapon)
	avatar.get_node("Upper").add_child(carried)
	carried.position=Vector3(0.10,0.13,-0.39 if weapon!=Arms.PISTOL else -0.51)
	carried.scale=Vector3.ONE*0.86
	attack_flash=Models.spark(weapon)
	carried.add_child(attack_flash)
	pose_weapon(0.0)

func note_source(origin: Vector3) -> void:
	var d=origin-position
	incoming=atan2(d.x,d.z)

func play_attack() -> void:
	impulse=1.0
	pose_weapon(impulse)

func pose_weapon(t: float) -> void:
	if not is_instance_valid(carried): return
	if weapon==Arms.KNIFE:
		var cut=sin((1.0-t)*PI)
		carried.position=Vector3(0.114-0.046*cut,0.04+0.035*t,-0.373-0.037*cut)
		carried.rotation=Vector3(0.56,-0.42+cut*1.28,0.17-cut)
	else:
		carried.position=Vector3(0.098,0.103+t*0.014,(-0.40 if weapon!=Arms.PISTOL else -0.49)+t*0.054)
		carried.rotation=Vector3(0.104*t,0.013*t,-0.064*t)
	if attack_flash: attack_flash.visible=weapon!=Arms.KNIFE and t>0.74

func equip(index: int) -> void:
	if not owns(index) or weapon==index: return
	reload_time=0
	switch_time=0.25
	show_weapon(index)

func cycle() -> void:
	if health<=0 or switch_time>0: return
	for step in range(1,Arms.NAMES.size()):
		var choice=(weapon+step)%Arms.NAMES.size()
		if owns(choice):
			equip(choice)
			return

func collect(caches: Array) -> void:
	if health<=0: return
	for item in caches:
		if not owns(item[0]) and position.distance_squared_to(item[1])<2.8:
			inventory|=1<<item[0]
			equip(item[0])
			return

func reload_magazine() -> void:
	if weapon!=Arms.KNIFE and health>0 and reload_time<=0 and ammo<Arms.SIZE[weapon]:
		reload_time=Arms.RELOAD[weapon]

func restock() -> void:
	drowned=false
	elapsed_death=-1.0
	if fall_mat!=null:
		for item in avatar.find_children("*","MeshInstance3D",true,false):
			if item!=attack_flash: item.material_override=null
		fall_mat=null
	impulse=0
	pose_weapon(0.0)
	avatar.rotation=Vector3.ZERO
	avatar.position=Vector3.ZERO
	avatar.visible=not local_view
	swing=0
	duck=0
	set_crouch(false)
	input_move=Vector2.ZERO
	fire_pending=false
	jump_pending=false
	fire_held=false
	jump_held=false
	input_age=1.0
	velocity=Vector3.ZERO
	history.clear()
	adjustment=Vector3.ZERO
	if title: title.show()
	magazines=Arms.SIZE.duplicate()
	reload_time=0
	switch_time=0
	cooldown=0

func set_crouch(value: bool) -> void:
	if crouched==value: return
	crouched=value
	capsule.shape.height=1.24 if value else 1.8
	capsule.position.y=capsule.shape.height*0.5

func down(water:=false) -> void:
	if elapsed_death>=0: return
	elapsed_death=0.0
	drowned=water
	health=0
	collision_layer=0
	respawn_time=3.0
	fire_pending=false
	jump_pending=false
	fire_held=false
	jump_held=false
	reload_time=0
	velocity=Vector3.ZERO
	history.clear()
	adjustment=Vector3.ZERO
	if title: title.hide()
	impulse=0.0
	if attack_flash: attack_flash.hide()
	if water or local_view: avatar.hide()

func collapse(dt: float,authority: bool) -> void:
	if elapsed_death<0: return
	elapsed_death+=dt
	if drowned: return
	if authority and not is_on_floor():
		velocity.y-=16*dt
		move_and_slide()
	if not avatar.visible: return
	# Fall backwards, stay on the ground for one second, then fade.
	var p=smoothstep(0.0,0.48,elapsed_death)
	avatar.rotation.x=p*1.54
	avatar.rotation.z=0.07*p
	avatar.position.y=p*0.215
	avatar.get_node("Upper").rotation=Vector3(-0.15*sin(PI*p),0.21*p,0.08*p)
	for s in [-1,1]:
		var leg=avatar.get_node("Left" if s<0 else "Right")
		leg.rotation=Vector3(0.47*sin(PI*p)+0.11*p,0,s*0.23*p)
		leg.get_node("Shin").rotation.x=-0.71*sin(PI*p)-0.16*p
	if elapsed_death>=1.77:
		avatar.hide()
	elif elapsed_death>1.48:
		if not fall_mat:
			fall_mat=StandardMaterial3D.new()
			fall_mat.vertex_color_use_as_albedo=true
			fall_mat.vertex_color_is_srgb=true
			fall_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			for item in avatar.find_children("*","MeshInstance3D",true,false):
				if item!=attack_flash: item.material_override=fall_mat
		fall_mat.albedo_color=Color(1,1,1,1.0-smoothstep(1.48,1.77,elapsed_death))

func animate_stride(delta: float) -> void:
	duck=move_toward(duck,1.0 if crouched else 0.0,delta*6.2)
	if title: title.position.y=2.02-duck*0.54
	if not avatar.visible: return
	impulse=move_toward(impulse,0.0,delta*(2.55 if weapon==Arms.KNIFE else 5.3))
	pose_weapon(impulse)
	var moved=position.distance_to(last_step)
	last_step=position
	gait+=minf(moved,0.4)*3.1
	swing=move_toward(swing,0.42 if moved>0.001 else 0.0,delta*3.0)
	for side in [-1,1]:
		var upper_leg=avatar.get_node("Left" if side<0 else "Right")
		var stride=sin(gait)*swing*side
		upper_leg.rotation=Vector3(stride*(1-duck*0.77)+duck*1.20,0,duck*side*0.16)
		upper_leg.get_node("Shin").rotation.x=-2.43*duck-maxf(stride,0.0)*0.63*(1.0-duck)
	avatar.position.y=absf(sin(gait))*swing*0.08-duck*0.50
	var upper=avatar.get_node("Upper")
	upper.position=Vector3(0,1.15,impulse*0.034)
	upper.rotation=Vector3(clampf(pitch,-0.75,0.75)-duck*0.11+impulse*0.103,sin(gait)*swing*0.11,cos(gait)*swing*0.06-impulse*0.046)
	if weapon==Arms.KNIFE: upper.rotation.y+=sin(impulse*PI)*0.42

func setup(id: int, group: int, local: bool, authoritative: bool, selected:=0, palette: int=-1) -> void:
	peer_id = id
	local_view=local
	team = group
	outfit=selected
	colors=preload("res://scripts/identities.gd").look(outfit,palette)
	collision_layer = 2 if authoritative else 0
	collision_mask=3 if authoritative else (1 if local else 0)
	floor_snap_length=0.27
	capsule=CollisionShape3D.new()
	capsule.shape=CapsuleShape3D.new()
	capsule.shape.height=1.8
	capsule.shape.radius=0.34
	capsule.position.y=0.9
	add_child(capsule)
	avatar=preload("res://scripts/visuals.gd").character(team,outfit,colors)
	avatar.visible=not local
	add_child(avatar)
	show_weapon(weapon)
	snapshot_position=position
	snapshot_yaw=rotation.y

func identify(value: String) -> void:
	nickname=value
	if local_view or peer_id<0: return
	if not title:
		title=Label3D.new()
		title.pixel_size=0.00165
		title.font_size=20
		title.outline_size=5
		title.no_depth_test=false
		title.fixed_size=true
		title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		title.visibility_range_end=34
		title.modulate=Color(preload("res://scripts/visuals.gd").TEAM_COLORS[posmod(team,8)]).lightened(0.22)
		var font=FontVariation.new()
		font.base_font=preload("res://interface/NotoSansArabic-Bold.ttf")
		font.fallbacks=[ThemeDB.fallback_font]
		title.font=font
		title.position.y=2.02
		add_child(title)
	title.text=value
	title.visible=health>0

func predict(seq: int,drive: Vector2,heading: float,jump: bool,dt: float) -> void:
	if not snapshot_ready or health<=0: return
	aim_yaw=heading
	jump_held=jump
	input_age=0.0
	move_body(drive,dt)
	history[seq]=position
	history.erase(seq-90)
	adjustment=adjustment.lerp(Vector3.ZERO,1.0-exp(-dt*20.0))

func reconcile(pos: Vector3,heading: float,speed_y: float,step: int) -> void:
	if not snapshot_ready or health<=0 or position.distance_to(pos)>3.0:
		position=pos
		rotation.y=heading
		history.clear()
		adjustment=Vector3.ZERO
		velocity.y=speed_y
		snapshot_ready=true
		return
	if step<=0 or not history.has(step): return
	var diff: Vector3=pos-history[step]
	if diff.length_squared()<0.0004: return
	if absf(diff.y)>0.21: velocity.y=speed_y
	# Shift outstanding predicted poses by the same correction. Only smooth the camera.
	position+=diff
	adjustment=(adjustment-diff).limit_length(0.37)
	for seq in history:
		if seq>=step: history[seq]+=diff

func apply_snapshot(new_position: Vector3, new_yaw: float) -> void:
	snapshot_age=0.0
	if not snapshot_ready or position.distance_to(new_position)>8.0:
		position=new_position
		rotation.y=new_yaw
	snapshot_position=new_position
	snapshot_yaw=new_yaw
	snapshot_ready=true

func interpolate_snapshot(delta: float) -> void:
	if not snapshot_ready: return
	snapshot_age+=delta
	var weight=1.0-exp(-delta*24.0)
	position=position.lerp(snapshot_position+remote_speed*minf(snapshot_age,0.055),weight)
	rotation.y=lerp_angle(rotation.y,snapshot_yaw,weight)

func simulate(delta: float) -> void:
	cooldown = maxf(0.0,cooldown-delta)
	switch_time=maxf(0.0,switch_time-delta)
	if reload_time > 0.0:
		reload_time -= delta
		if reload_time <= 0.0:
			ammo = Arms.SIZE[weapon]
	if health <= 0:
		return
	input_age += delta
	var drive = input_move if input_age < 0.28 else Vector2.ZERO
	applied_ticks+=1
	move_body(drive,delta)
	if weapon!=Arms.KNIFE and input_age<0.28 and ammo==0 and fire_held:
		reload_magazine()

func move_body(drive: Vector2,dt: float) -> void:
	rotation.y = aim_yaw
	var direction = Basis(Vector3.UP,aim_yaw) * Vector3(drive.x,0,drive.y)
	var speed=2.35 if crouched else 5.2
	velocity.x=direction.x*speed
	velocity.z=direction.z*speed
	velocity.y-=16.0*dt
	if (jump_held or jump_pending) and not crouched and input_age<0.22 and is_on_floor():
		velocity.y=5.5
	jump_pending=false
	move_and_slide()
