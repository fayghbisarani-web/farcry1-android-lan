extends CharacterBody3D
## Host simulates all player movement. Clients render authoritative snapshots.
var peer_id := 0
var team := 0
var outfit := 0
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
	if health>0 and reload_time<=0 and ammo<Arms.SIZE[weapon]:
		reload_time=Arms.RELOAD[weapon]

func restock() -> void:
	drowned=false
	magazines=Arms.SIZE.duplicate()
	reload_time=0
	switch_time=0
	cooldown=0

func animate_stride(delta: float) -> void:
	if not avatar.visible: return
	var moved=position.distance_to(last_step)
	last_step=position
	gait+=minf(moved,0.4)*3.1
	swing=move_toward(swing,0.42 if moved>0.001 else 0.0,delta*3.0)
	avatar.get_node("Left").rotation.x=sin(gait)*swing
	avatar.get_node("Right").rotation.x=-sin(gait)*swing
	avatar.position.y=absf(sin(gait))*swing*0.08
	avatar.get_node("Upper").rotation=Vector3(clampf(pitch,-0.75,0.75),sin(gait)*swing*0.11,cos(gait)*swing*0.06)

func setup(id: int, group: int, local: bool, authoritative: bool, selected:=0) -> void:
	peer_id = id
	local_view=local
	team = group
	outfit=selected
	collision_layer = 2 if authoritative else 0
	collision_mask = 3 if authoritative else 0
	var collision = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.34
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	avatar = preload("res://scripts/visuals.gd").character(team,outfit)
	avatar.visible = not local
	add_child(avatar)
	show_weapon(weapon)
	snapshot_position=position
	snapshot_yaw=rotation.y

func apply_snapshot(new_position: Vector3, new_yaw: float) -> void:
	if not snapshot_ready or position.distance_to(new_position)>8.0:
		position=new_position
		rotation.y=new_yaw
	snapshot_position=new_position
	snapshot_yaw=new_yaw
	snapshot_ready=true

func interpolate_snapshot(delta: float) -> void:
	if not snapshot_ready: return
	var weight=minf(delta*14.0,1.0)
	position=position.lerp(snapshot_position,weight)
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
	var drive = input_move if input_age < 0.65 else Vector2.ZERO
	rotation.y = aim_yaw
	var direction = Basis(Vector3.UP,aim_yaw) * Vector3(drive.x,0,drive.y)
	velocity.x = direction.x * 5.2
	velocity.z = direction.z * 5.2
	velocity.y -= 16.0*delta
	if jump_held and input_age < 0.65 and is_on_floor():
		velocity.y = 5.5
	move_and_slide()
	if input_age<0.65 and ammo==0 and fire_held:
		reload_magazine()
