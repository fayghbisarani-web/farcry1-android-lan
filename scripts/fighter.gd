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
var avatar: MeshInstance3D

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
	avatar = MeshInstance3D.new()
	var mesh = CapsuleMesh.new()
	mesh.height = 1.8
	mesh.radius = 0.34
	avatar.mesh = mesh
	avatar.position.y = 0.9
	var m = StandardMaterial3D.new()
	var palette = [Color("#51c2b9"),Color("#e4a95c"),Color("#a8a2e9"),Color("#e07987"),Color("#d0d5a7"),Color("#69a3c8"),Color("#ad805f"),Color("#a2ca85")]
	m.albedo_color = palette[posmod(team,palette.size())]
	avatar.material_override = m
	avatar.visible = not local
	add_child(avatar)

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
	if (reload_held or (ammo == 0 and fire_held)) and reload_time <= 0.0 and ammo < 24:
		reload_time = 1.35
