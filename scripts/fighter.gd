extends CharacterBody3D
## Host simulates all player movement. Clients render authoritative snapshots.
var peer_id := 0
var team := 0
var health := 100
var ammo := 24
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
var reload_held := false
var input_age := 0.0
var avatar: Node3D
var snapshot_position := Vector3.ZERO
var snapshot_yaw := 0.0
var snapshot_ready := false
var gait:=0.0
var last_step:=Vector3.ZERO
var swing:=0.0

func animate_stride(delta: float) -> void:
	if not avatar.visible: return
	var moved=position.distance_to(last_step)
	last_step=position
	gait+=minf(moved,0.4)*3.1
	swing=move_toward(swing,0.42 if moved>0.001 else 0.0,delta*3.0)
	avatar.get_node("Left").rotation.x=sin(gait)*swing
	avatar.get_node("Right").rotation.x=-sin(gait)*swing
	avatar.position.y=absf(sin(gait))*swing*0.08

func setup(id: int, group: int, local: bool, authoritative: bool) -> void:
	peer_id = id
	team = group
	collision_layer = 2 if authoritative else 0
	collision_mask = 3 if authoritative else 0
	var collision = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.34
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	avatar = preload("res://scripts/visuals.gd").character(team)
	avatar.visible = not local
	add_child(avatar)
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
	if reload_time > 0.0:
		reload_time -= delta
		if reload_time <= 0.0:
			ammo = 24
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
	if input_age<0.65 and (reload_held or (ammo == 0 and fire_held)) and reload_time <= 0.0 and ammo < 24:
		reload_time = 1.35
