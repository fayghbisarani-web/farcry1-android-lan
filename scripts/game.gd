extends Node
## Verdant Frontier v0.3. Host-authoritative LAN prototype.
const Arena = preload("res://scripts/arena.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Touch = preload("res://scripts/touch_hud.gd")
const Catalog=preload("res://scripts/catalog.gd")
const Visuals=preload("res://scripts/visuals.gd")
const PORT = 27888
const PROTOCOL = 3
const MAX_PLAYERS = 8
const MENU_SIZE = Vector2(520,674)
const MODES = ["Free for all","Pairs (2 per team)","Squads (4 per team)"]
var arena: Node3D
var camera: Camera3D
var preview_camera: Camera3D
var canvas: CanvasLayer
var menu: Control
var menu_panel: PanelContainer
var hud: Control
var touch: Control
var status: Label
var stats: Label
var roster: Label
var address: LineEdit
var mode_select: OptionButton
var map_select: OptionButton
var map_description: Label
var host_label: Label
var players: Dictionary = {}
var slots: Dictionary = {}
var joined := false
var hosting := false
var training := false
var mode := 0
var yaw := 0.0
var pitch := 0.0
var tick := 0.0
var send_tick := 0.0
var waiting := false
var leaving := false
var leave_queue: Array[int]=[]
var leave_tick:=0.0
var wait_time := 0.0
var flash := 0.0
var gun: Node3D
var shot_light: OmniLight3D
var targets: Array = []
var training_hits := 0

func _ready() -> void:
	arena = Arena.new()
	arena.name = "Arena"
	add_child(arena)
	preview_camera = Camera3D.new()
	arena.add_child(preview_camera)
	preview_camera.position=Vector3(32,22,42)
	preview_camera.look_at(Vector3(0,0,0))
	preview_camera.current=true
	camera=Camera3D.new()
	arena.add_child(camera)
	camera.fov=83
	camera.near=0.07
	gun=Visuals.rifle()
	gun.position=Vector3(0.29,-0.23,-0.57)
	camera.add_child(gun)
	# Forearms are a separate stylized first-person model.
	var gloves=Visuals.material(Color("#38473d"))
	Visuals.box(gun,Vector3(0.09,-0.11,0.12),Vector3(0.15,0.14,0.27),gloves,Vector3(-10,0,-12))
	Visuals.box(gun,Vector3(-0.085,-0.08,-0.28),Vector3(0.13,0.12,0.26),gloves,Vector3(12,0,14))
	shot_light=OmniLight3D.new()
	shot_light.light_color=Color("#f8ae52")
	shot_light.omni_range=2.2
	shot_light.light_energy=0.0
	shot_light.position=Vector3(0.29,-0.23,-1.05)
	camera.add_child(shot_light)
	build_ui()
	get_viewport().size_changed.connect(fit_menu)
	call_deferred("fit_menu")
	multiplayer.peer_connected.connect(on_peer_connected)
	multiplayer.peer_disconnected.connect(on_peer_disconnected)
	multiplayer.connected_to_server.connect(on_connected)
	multiplayer.connection_failed.connect(func(): end_session("Connection failed. Check host IP and Wi-Fi."))
	multiplayer.server_disconnected.connect(func(): end_session("Returned to menu." if leaving else "Host disconnected."))

func button(text: String, parent: Control, action: Callable) -> Button:
	var b=Button.new()
	b.text=text
	b.custom_minimum_size.y=48
	b.add_theme_font_size_override("font_size",19)
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func label(text: String, parent: Control, size: int) -> Label:
	var l=Label.new()
	l.text=text
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color("#edf3e6"))
	l.add_theme_color_override("font_shadow_color",Color("#142122"))
	l.add_theme_constant_override("shadow_offset_x",2)
	l.add_theme_constant_override("shadow_offset_y",2)
	parent.add_child(l)
	return l

func build_ui() -> void:
	canvas=CanvasLayer.new()
	add_child(canvas)
	menu=Control.new()
	canvas.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Android follows the device locale. On Persian/Arabic phones an inherited RTL
	# layout mirrored the manually positioned menu almost completely off-screen.
	# Keep the game UI spatially LTR and center it with anchors so it remains
	# visible across aspect ratios and display cutouts.
	menu.layout_direction=Control.LAYOUT_DIRECTION_LTR
	menu_panel=PanelContainer.new()
	menu_panel.name="MainMenuPanel"
	menu.add_child(menu_panel)
	menu_panel.layout_direction=Control.LAYOUT_DIRECTION_LTR
	menu_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	menu_panel.custom_minimum_size=MENU_SIZE
	menu_panel.size=MENU_SIZE
	var style=StyleBoxFlat.new()
	style.bg_color=Color(0.055,0.10,0.11,0.94)
	style.border_color=Color("#719883")
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.content_margin_left=28
	style.content_margin_right=28
	style.content_margin_top=20
	style.content_margin_bottom=20
	menu_panel.add_theme_stylebox_override("panel",style)
	var stack=VBoxContainer.new()
	menu_panel.add_child(stack)
	stack.layout_direction=Control.LAYOUT_DIRECTION_LTR
	stack.add_theme_constant_override("separation",7)
	label("VERDANT FRONTIER",stack,34)
	label("LAN FPS  •  v0.3.0  •  1–8 players",stack,17)
	map_select=OptionButton.new()
	stack.add_child(map_select)
	map_select.custom_minimum_size.y=44
	map_select.add_theme_font_size_override("font_size",18)
	for map_id in Catalog.IDS:
		map_select.add_item(Catalog.read_map(map_id)["name"])
	map_select.item_selected.connect(func(index): select_map(Catalog.IDS[index]))
	map_description=label(str(arena.map_data["description"]),stack,15)
	map_description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	map_description.custom_minimum_size=Vector2(450,38)
	button("Offline training",stack,func(): start_training())
	mode_select=OptionButton.new()
	stack.add_child(mode_select)
	mode_select.custom_minimum_size.y=46
	mode_select.add_theme_font_size_override("font_size",18)
	for name_text in MODES: mode_select.add_item(name_text)
	button("Host LAN match",stack,func(): start_host(mode_select.selected,PORT))
	label("Join with host's local IP",stack,18)
	address=LineEdit.new()
	address.placeholder_text="192.168.x.x"
	address.custom_minimum_size.y=48
	address.add_theme_font_size_override("font_size",20)
	stack.add_child(address)
	button("Join LAN match",stack,func(): start_client(address.text.strip_edges(),PORT))
	status=label("Same Wi-Fi / hotspot. No internet required.",stack,17)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size=Vector2(420,60)
	hud=Control.new()
	canvas.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	touch=Touch.new()
	hud.add_child(touch)
	touch.touch_enabled=OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
	var header=HBoxContainer.new()
	hud.add_child(header)
	header.position=Vector2(20,14)
	header.add_theme_constant_override("separation",18)
	var back=button("QUIT",header,request_exit)
	back.custom_minimum_size=Vector2(90,40)
	stats=label("",header,22)
	host_label=label("",hud,16)
	host_label.position=Vector2(20,70)
	roster=label("",hud,18)
	roster.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	roster.offset_left=-245
	roster.offset_right=-12
	roster.offset_top=17
	roster.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	hud.hide()

func fit_menu() -> void:
	if not is_instance_valid(menu_panel): return
	var view_size=get_viewport().get_visible_rect().size
	if view_size.x<=0 or view_size.y<=0: return
	var fit_scale=minf(1.0,minf((view_size.x-24.0)/MENU_SIZE.x,(view_size.y-24.0)/MENU_SIZE.y))
	fit_scale=maxf(0.35,fit_scale)
	menu_panel.scale=Vector2.ONE*fit_scale
	menu_panel.position=(view_size-MENU_SIZE*fit_scale)*0.5

func private_ipv4_rank(value: String) -> int:
	if value.begins_with("192.168."): return 0
	if value.begins_with("10."): return 1
	if value.begins_with("172."):
		var parts=value.split(".")
		if parts.size()==4 and int(parts[1])>=16 and int(parts[1])<=31: return 2
	return 3

func host_ips() -> String:
	var ips: Array[String]=[]
	for value in IP.get_local_addresses():
		if value.contains(".") and not value.begins_with("127.") and not value.begins_with("169.254."):
			if not ips.has(value): ips.append(value)
	ips.sort_custom(func(a,b): return private_ipv4_rank(a)<private_ipv4_rank(b))
	return ", ".join(ips) if not ips.is_empty() else "NO LAN IP"

func select_map(id: String) -> bool:
	if not Catalog.IDS.has(id) or joined: return false
	if arena.map_id!=id and not arena.load_map(id): return false
	var extent=float(arena.map_data["extent"])
	preview_camera.position=Vector3(extent*0.56,extent*0.38,extent*0.72)
	preview_camera.look_at(Vector3.ZERO)
	if is_instance_valid(map_select): map_select.select(Catalog.IDS.find(id))
	if is_instance_valid(map_description): map_description.text=str(arena.map_data["description"])
	return true

func start_training(id: String="") -> bool:
	end_session("")
	if not id.is_empty() and not select_map(id): return false
	training=true
	hosting=true
	mode=0
	add_player(1,0,0)
	for i in range(5):
		var target=arena.box_at(Vector3(-10+i*5,1.0,-9),Vector3(0.9,1.65,0.4),arena.mat(Color("#dc9863")),true)
		targets.append(target)
	enter_game()
	return true

func start_host(selected: int, port: int = PORT, map_id: String="") -> bool:
	end_session("")
	if not map_id.is_empty() and not select_map(map_id): return false
	var peer=ENetMultiplayerPeer.new()
	var result=peer.create_server(port,MAX_PLAYERS-1)
	if result!=OK:
		status.text="Could not host: "+error_string(result)
		return false
	multiplayer.multiplayer_peer=peer
	hosting=true
	mode=clampi(selected,0,2)
	add_player(1,0,0)
	enter_game()
	return true

func start_client(ip: String, port: int = PORT) -> bool:
	end_session("")
	if not ip.is_valid_ip_address():
		status.text="Enter host's local IP address."
		return false
	var peer=ENetMultiplayerPeer.new()
	var result=peer.create_client(ip,port)
	if result!=OK:
		status.text="Could not connect: "+error_string(result)
		return false
	multiplayer.multiplayer_peer=peer
	waiting=true
	wait_time=0
	status.text="Connecting to "+ip+"…"
	return true

func enter_game() -> void:
	waiting=false
	joined=true
	menu.hide()
	hud.show()
	camera.current=true
	if not touch.touch_enabled:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	host_label.text=str(arena.map_data["name"]).to_upper()+"   •   "+("TRAINING" if training else (("HOST  "+host_ips()+"  •  UDP "+str(PORT)) if hosting else "CLIENT   •   "+MODES[mode]))

func request_exit() -> void:
	if joined and not hosting and not leaving:
		leaving=true
		leave_request.rpc_id(1)
		return
	end_session("Returned to menu.")

@rpc("any_peer","call_remote","reliable")
func leave_request() -> void:
	if not hosting or training: return
	var id=multiplayer.get_remote_sender_id()
	if players.has(id) and not leave_queue.has(id):
		leave_queue.append(id)

func end_session(message: String) -> void:
	waiting=false
	leaving=false
	leave_queue.clear()
	joined=false
	hosting=false
	training=false
	training_hits=0
	for target in targets: target.queue_free()
	targets.clear()
	for p in players.values():
		p.queue_free()
	players.clear()
	slots.clear()
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer=null
	yaw=0
	pitch=0
	if is_instance_valid(touch): touch.reset()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(preview_camera): preview_camera.current=true
	if is_instance_valid(menu): menu.show()
	if is_instance_valid(hud): hud.hide()
	if is_instance_valid(status): status.text=message if not message.is_empty() else "Same Wi-Fi / hotspot. No internet required."

func local_id() -> int:
	return 1 if hosting else multiplayer.get_unique_id()

func add_player(id: int, slot: int, team: int) -> void:
	if players.has(id): return
	var p=Fighter.new()
	p.name="P_"+str(id)
	arena.add_child(p)
	p.setup(id,team,id==local_id(),hosting)
	p.position=arena.spawn_point(slot)
	players[id]=p
	slots[id]=slot

func remove_player(id: int) -> void:
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
		slots.erase(id)

func on_peer_connected(_id: int) -> void:
	pass # Wait for the protocol handshake.

func on_peer_disconnected(id: int) -> void:
	if hosting:
		remove_player(id)

func on_connected() -> void:
	hello.rpc_id(1,PROTOCOL)

@rpc("any_peer","call_remote","reliable")
func hello(version: int) -> void:
	if not hosting or training: return
	var id=multiplayer.get_remote_sender_id()
	if version!=PROTOCOL or players.size()>=MAX_PLAYERS:
		rejected.rpc_id(id,"Incompatible or full match.")
		return
	if players.has(id): return
	var slot=0
	for i in range(MAX_PLAYERS):
		if not slots.values().has(i):
			slot=i
			break
	var team=slot if mode==0 else (floori(slot/2.0) if mode==1 else floori(slot/4.0))
	add_player(id,slot,team)
	welcome.rpc_id(id,mode,arena.map_id,Catalog.digest(arena.map_id))

@rpc("authority","call_remote","reliable")
func rejected(message: String) -> void:
	end_session(message)

@rpc("authority","call_remote","reliable")
func welcome(match_mode: int, id: String, map_hash: String) -> void:
	if not Catalog.IDS.has(id) or Catalog.digest(id)!=map_hash:
		end_session("Map data differs from host. Install the same game update.")
		return
	if not select_map(id):
		end_session("Unable to load host map.")
		return
	mode=match_mode
	enter_game()

@rpc("any_peer","call_remote","unreliable_ordered")
func receive_input(movement: Vector2, new_yaw: float, new_pitch: float, fire: bool, jump: bool, reload: bool) -> void:
	if not hosting: return
	if not movement.is_finite() or not is_finite(new_yaw) or not is_finite(new_pitch): return
	apply_input(multiplayer.get_remote_sender_id(),movement,new_yaw,new_pitch,fire,jump,reload)

func apply_input(id: int, movement: Vector2, new_yaw: float, new_pitch: float, fire: bool, jump: bool, reload: bool) -> void:
	if not players.has(id): return
	var p=players[id]
	p.input_move=movement.limit_length()
	p.aim_yaw=wrapf(new_yaw,-PI,PI)
	p.pitch=clampf(new_pitch,-1.45,1.45)
	p.fire_held=fire
	p.jump_held=jump
	p.reload_held=reload
	p.input_age=0.0

func _unhandled_input(event: InputEvent) -> void:
	if not joined: return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*0.0025
		pitch=clampf(pitch-event.relative.y*0.0025,-1.45,1.45)
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		request_exit()

func read_input() -> Array:
	var look=touch.take_look()
	yaw=wrapf(yaw-look.x*0.0038,-PI,PI)
	pitch=clampf(pitch-look.y*0.0038,-1.45,1.45)
	var move: Vector2=touch.move
	if not touch.touch_enabled:
		move+=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	return [move.limit_length(),yaw,pitch,touch.firing or (not touch.touch_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)),touch.jumping or Input.is_key_pressed(KEY_SPACE),touch.reloading or Input.is_key_pressed(KEY_R)]

func _physics_process(delta: float) -> void:
	if waiting:
		wait_time+=delta
		if wait_time>10: end_session("Connection timed out. Check hotspot and IP.")
	if not joined: return
	if leaving: return
	if hosting and not leave_queue.is_empty():
		leave_tick+=delta
		if leave_tick>=0.20:
			leave_tick=0.0
			var departing=leave_queue.pop_front()
			remove_player(departing)
			if peer_ready(departing):
				multiplayer.multiplayer_peer.disconnect_peer(departing)
	var input=read_input()
	send_tick+=delta
	if hosting:
		apply_input(1,input[0],input[1],input[2],input[3],input[4],input[5])
	elif send_tick>=0.033:
		receive_input.rpc_id(1,input[0],input[1],input[2],input[3],input[4],input[5])
		send_tick=0.0
	if hosting:
		for id in players.keys():
			var p=players[id]
			if p.health<=0:
				p.respawn_time-=delta
				if p.respawn_time<=0:
					p.position=arena.spawn_point(slots[id])
					p.health=100
					p.ammo=24
					p.reload_time=0
					p.velocity=Vector3.ZERO
					p.collision_layer=2
					p.avatar.visible=id!=local_id()
				continue
			p.simulate(delta)
			if p.fire_held and p.input_age<0.65 and p.cooldown<=0 and p.reload_time<=0 and p.ammo>0:
				shoot(p)
		tick+=delta
		if tick>=0.05 and not training:
			tick=0
			var state=make_snapshot()
			for recipient in players.keys():
				if recipient!=1 and peer_ready(recipient):
					snapshot.rpc_id(recipient,state)
	else:
		for player in players.values():
			player.interpolate_snapshot(delta)
	var id=local_id()
	if players.has(id):
		var local=players[id]
		var desired_camera=local.position+Vector3.UP*1.6
		if hosting or camera.position.distance_to(desired_camera)>8.0:
			camera.position=desired_camera
		else:
			camera.position=camera.position.lerp(desired_camera,minf(delta*18.0,1.0))
		camera.rotation=Vector3(pitch,yaw,0)
		stats.text="HP %03d   |   AMMO %02d   |   SCORE %d" % [local.health,local.ammo,local.score]
		if local.health<=0: stats.text+="   RESPAWNING…"
		elif local.reload_time>0: stats.text+="   RELOADING"
		roster.text=("TARGET HITS: "+str(training_hits)) if training else ("%d / 8 PLAYERS\n%s" % [players.size(),MODES[mode]])
	flash=maxf(0,flash-delta)
	shot_light.light_energy=3.0 if flash>0 else 0.0
	gun.position.z=lerpf(gun.position.z,-0.49 if flash>0 else -0.57,minf(delta*22,1.0))

func shoot(p: CharacterBody3D) -> void:
	p.ammo-=1
	p.cooldown=0.19
	var eye=p.position+Vector3.UP*1.6
	var direction=Basis(Vector3.UP,p.aim_yaw)*Basis(Vector3.RIGHT,p.pitch)*Vector3.FORWARD
	var query=PhysicsRayQueryParameters3D.create(eye,eye+direction*100,3,[p.get_rid()])
	var hit=arena.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var victim=hit["collider"]
		if victim in targets:
			training_hits+=1
			p.score+=1
		elif victim in players.values() and victim.health>0 and (mode==0 or victim.team!=p.team):
			victim.health=maxi(0,victim.health-25)
			if victim.health==0:
				p.score+=1
				victim.deaths+=1
				victim.respawn_time=3.0
				victim.collision_layer=0
				victim.avatar.hide()
	if p.peer_id==1:
		flash=0.055
	elif not training and peer_ready(p.peer_id):
		shot_feedback.rpc_id(p.peer_id)

@rpc("authority","call_remote","unreliable")
func shot_feedback() -> void:
	flash=0.055

func peer_ready(id: int) -> bool:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.get_peers().has(id):
		return false
	var network=multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if network==null: return false
	var peer=network.get_peer(id)
	return peer!=null and peer.get_state()==ENetPacketPeer.STATE_CONNECTED and peer.get_channels()>0

func make_snapshot() -> Array:
	var state=[]
	for id in players:
		var p=players[id]
		state.append([id,slots[id],p.team,p.position,p.rotation.y,p.health,p.ammo,p.score,p.deaths,maxf(0,p.reload_time)])
	return state

@rpc("authority","call_remote","unreliable_ordered")
func snapshot(state: Array) -> void:
	if hosting or not joined: return
	var seen=[]
	for row in state:
		var id=int(row[0])
		seen.append(id)
		add_player(id,int(row[1]),int(row[2]))
		var p=players[id]
		p.apply_snapshot(row[3],row[4])
		p.health=row[5]
		p.ammo=row[6]
		p.score=row[7]
		p.deaths=row[8]
		p.reload_time=row[9]
		p.avatar.visible=id!=local_id() and p.health>0
	for id in players.keys():
		if not seen.has(id): remove_player(id)
