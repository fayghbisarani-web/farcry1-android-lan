extends SubViewportContainer
## A small, independent weapon pass prevents near walls obscuring the hands.
const Gear=preload("res://scripts/equipment.gd")
const A=preload("res://scripts/armory.gd")
var layer=SubViewport.new()
var held: Node3D
var muzzle: MeshInstance3D
var pulse: OmniLight3D
var kind:=-1
var outfit:=0
var colors:=-1
var recoil:=0.0
var draw_time:=0.0
var gait:=0.0
var walk:=0.0
var origin:=Vector3.ZERO
var rot:=Vector3.ZERO

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.own_world_3d=true
	layer.transparent_bg=true
	layer.handle_input_locally=false
	layer.disable_3d=false
	layer.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	stretch=true
	add_child(layer)
	var eye=Camera3D.new()
	eye.fov=57
	eye.near=0.02
	eye.far=4
	eye.environment=Environment.new()
	eye.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	eye.environment.ambient_light_color=Color("#bdd3ed")
	eye.environment.ambient_light_energy=0.46
	layer.add_child(eye)
	var key=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-46,-46,0)
	key.light_color=Color("#fff5d8")
	key.light_energy=0.98
	layer.add_child(key)
	var rim=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-22,148,0)
	rim.light_color=Color("#a3d8ff")
	rim.light_energy=0.74
	layer.add_child(rim)
	visibility_changed.connect(func(): layer.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED)

func change(index: int,instant:=false) -> void:
	if is_instance_valid(held):
		held.hide()
		held.queue_free()
	kind=index
	held=Gear.world_weapon(index)
	held.add_child(Gear.part(index,"Hands",outfit,colors))
	layer.add_child(held)
	# Keep the rear sight clear of the touch controls at 16:9.
	origin=Vector3(0.143,-0.167,-0.49)
	rot=Vector3(2.4,12,-4.0)
	if index==A.KNIFE:
		origin=Vector3(0.151,-0.125,-0.531)
		rot=Vector3(13,56,-7)
	elif index==A.PISTOL:
		origin=Vector3(0.113,-0.12,-0.392)
		rot=Vector3(3.0,17,-9.0)
	elif index==A.SNIPER:
		origin=Vector3(0.143,-0.216,-0.629)
		rot=Vector3(3.2,8.5,-4.5)
	elif index==A.LMG:
		origin=Vector3(0.201,-0.19,-0.495)
		rot=Vector3(2.8,8.0,-3.5)
	draw_time=0 if instant else 0.25
	recoil=0
	muzzle=Gear.spark(index)
	held.add_child(muzzle)
	pulse=OmniLight3D.new()
	pulse.light_color=Color("#ffac52")
	pulse.omni_range=0.9
	pulse.position=muzzle.position+Vector3(0,0.08,0.08)
	pulse.light_energy=0
	held.add_child(pulse)
	held.position=origin
	held.rotation_degrees=rot

func step(player,aim: bool,moving: bool,dt: float) -> void:
	if player.weapon!=kind: change(player.weapon)
	var loading=player.reload_time>0
	visible=player.health>0 and (not aim or loading)
	draw_time=maxf(draw_time-dt,0)
	recoil=move_toward(recoil,0.0,dt*(2.5 if kind==A.KNIFE else 7.0))
	walk=move_toward(walk,1.0 if moving else 0.0,dt*6.0)
	gait+=dt*(2.4+walk*7.6)
	var mag=clampf(1.0-player.reload_time/A.RELOAD[kind],0,1) if loading else 1.0
	var roll=sin(PI*mag) if loading else 0.0
	var draw=draw_time*4.0
	held.position=origin+Vector3(sin(gait)*walk*0.009,cos(gait*2)*walk*0.008+sin(gait)*0.0015,0)
	held.position+=Vector3(-0.104*roll,-0.18*draw+0.032*roll,0.043*recoil-0.085*roll)
	held.rotation_degrees=rot+Vector3(recoil*5.8+roll*14-draw*26,roll*18,-roll*54-draw*16)
	if kind==A.KNIFE:
		var phase=1.0-recoil
		var swing=sin(PI*smoothstep(0.0,1.0,phase))
		held.position+=Vector3(-0.32*swing,0.087*sin(phase*TAU)-0.014*swing,-0.18*swing)
		held.rotation_degrees+=Vector3(9*swing,31*swing,-57*swing)
		return
	held.get_node("Magazine").position.y=-0.26*roll*roll
	muzzle.visible=recoil>A.KICK[kind]-0.245
	pulse.light_energy=1.2 if muzzle.visible else 0.0
