extends Node
## Verdant Frontier v0.5. Offline operation and host-authoritative LAN.
const Operation=preload("res://scripts/operation.gd")
const Sounds=preload("res://scripts/sounds.gd")
const Arena = preload("res://scripts/arena.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Touch = preload("res://scripts/touch_hud.gd")
const Catalog=preload("res://scripts/catalog.gd")
const Visuals=preload("res://scripts/visuals.gd")
const Arms=preload("res://scripts/armory.gd")
const Viewmodel=preload("res://scripts/viewmodel.gd")
const Supplies=preload("res://scripts/supplies.gd")
const PORT = 27888
const PROTOCOL = 5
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
var gun=Viewmodel.new()
var supplies
var last_inventory:=Arms.START
var targets: Array = []
var training_hits := 0
var operation
var aiming:=false
var sfx=Sounds.new()
var debrief: PanelContainer
var summary: Label
var prior_hp:=100
var loading:=false
var leave_timeout:=0.0
var action_latch:=[false,false]

func _ready() -> void:
	add_child(sfx)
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
	build_ui()
	select_map(arena.map_id)
	get_viewport().size_changed.connect(fit_menu)
	call_deferred("fit_menu")
	multiplayer.peer_connected.connect(on_peer_connected)
	multiplayer.peer_disconnected.connect(on_peer_disconnected)
	multiplayer.connected_to_server.connect(on_connected)
	multiplayer.connection_failed.connect(func(): end_session("Connection failed. Check host IP and Wi-Fi."))
	multiplayer.server_disconnected.connect(func(): end_session("Returned to menu." if leaving else "Host disconnected."))

func paint(b: Button,primary:=false) -> void:
	for state in ["normal","hover","pressed","focus"]:
		var shape=StyleBoxFlat.new()
		shape.set_corner_radius_all(7)
		shape.content_margin_left=12
		shape.content_margin_right=12
		shape.bg_color=Color("#ffc55c") if primary else Color("#1b393a")
		if state=="pressed": shape.bg_color=shape.bg_color.darkened(0.13)
		if state=="hover": shape.bg_color=shape.bg_color.lightened(0.08)
		if state=="focus":
			shape.draw_center=false
			shape.border_color=Color("#fff4d8")
			shape.set_border_width_all(2)
		b.add_theme_stylebox_override(state,shape)
	for key in ["font_color","font_pressed_color","font_hover_color","font_focus_color"]:
		b.add_theme_color_override(key,Color("#162324") if primary else Color("#ecf5eb"))

func button(text: String, parent: Control, action: Callable) -> Button:
	var b=Button.new()
	b.text=text
	b.custom_minimum_size.y=48
	b.add_theme_font_size_override("font_size",19)
	parent.add_child(b)
	b.pressed.connect(action)
	paint(b)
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
	# Keep the game UI spatially LTR and fit the panel to the viewport so it remains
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
	style.bg_color=Color(0.021,0.076,0.085,0.955)
	style.border_color=Color("#47766e")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left=28
	style.content_margin_right=28
	style.content_margin_top=20
	style.content_margin_bottom=20
	menu_panel.add_theme_stylebox_override("panel",style)
	var stack=VBoxContainer.new()
	menu_panel.add_child(stack)
	stack.layout_direction=Control.LAYOUT_DIRECTION_LTR
	stack.add_theme_constant_override("separation",8)
	label("RECON   /   01      •      FIELD TEST   0.5.0",stack,15).add_theme_color_override("font_color",Color("#7dddd0"))
	label("VERDANT FRONTIER",stack,36)
	var solo=button("PLAY SOLO   /   Signal Run",stack,start_operation)
	solo.custom_minimum_size.y=60
	paint(solo,true)
	label("Scout the relay, recover the data and extract.",stack,17)
	stack.add_child(HSeparator.new())
	label("PRACTICE   /   LOCAL MULTIPLAYER",stack,16).add_theme_color_override("font_color",Color("#7dddd0"))
	map_select=OptionButton.new()
	stack.add_child(map_select)
	map_select.custom_minimum_size.y=44
	map_select.add_theme_font_size_override("font_size",18)
	paint(map_select)
	for map_id in Catalog.IDS:
		map_select.add_item(Catalog.read_map(map_id)["name"])
	map_select.item_selected.connect(func(index): select_map(Catalog.IDS[index]))
	map_description=label(str(arena.map_data["description"]),stack,15)
	map_description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	map_description.custom_minimum_size=Vector2(450,38)
	button("Target practice",stack,func(): start_training())
	mode_select=OptionButton.new()
	stack.add_child(mode_select)
	mode_select.custom_minimum_size.y=46
	mode_select.add_theme_font_size_override("font_size",18)
	paint(mode_select)
	for name_text in MODES: mode_select.add_item(name_text)
	button("Host LAN match",stack,func(): start_host(mode_select.selected,PORT))
	var row=HBoxContainer.new()
	stack.add_child(row)
	address=LineEdit.new()
	address.placeholder_text="Host IP    192.168.x.x"
	address.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_DEFAULT
	address.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	address.max_length=45
	address.custom_minimum_size.y=48
	address.add_theme_font_size_override("font_size",20)
	row.add_child(address)
	button("Join LAN",row,func(): start_client(address.text.strip_edges(),PORT))
	status=label("Same Wi-Fi / hotspot. No internet required.",stack,17)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size=Vector2(420,46)
	hud=Control.new()
	hud.layout_direction=Control.LAYOUT_DIRECTION_LTR
	canvas.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(gun)
	touch=Touch.new()
	touch.cycle_pressed.connect(func(): gear_action(true))
	touch.reload_pressed.connect(func(): gear_action(false))
	hud.add_child(touch)
	touch.touch_enabled=OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
	var header=HBoxContainer.new()
	hud.add_child(header)
	header.position=Vector2(48,18)
	header.add_theme_constant_override("separation",18)
	var back=button("QUIT",header,request_exit)
	back.custom_minimum_size=Vector2(90,40)
	stats=label("",header,22)
	host_label=label("",hud,16)
	host_label.position=Vector2(48,76)
	host_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	host_label.size=Vector2(670,64)
	roster=label("",hud,18)
	roster.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	roster.offset_left=-405
	roster.offset_right=-48
	roster.offset_top=17
	roster.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	hud.hide()
	debrief=PanelContainer.new()
	debrief.layout_direction=Control.LAYOUT_DIRECTION_LTR
	canvas.add_child(debrief)
	debrief.add_theme_stylebox_override("panel",style)
	debrief.set_anchors_preset(Control.PRESET_CENTER)
	debrief.size=Vector2(490,290)
	debrief.position=(get_viewport().get_visible_rect().size-debrief.size)*0.5
	var result=VBoxContainer.new()
	result.add_theme_constant_override("separation",14)
	debrief.add_child(result)
	label("SIGNAL RECOVERED",result,32).add_theme_color_override("font_color",Color("#ffc55c"))
	summary=label("",result,19)
	paint(button("Play again",result,start_operation),true)
	button("Main menu",result,request_exit)
	debrief.hide()

func fit_menu() -> void:
	if not is_instance_valid(menu_panel): return
	var view_size=get_viewport().get_visible_rect().size
	if view_size.x<=0 or view_size.y<=0: return
	var fit_scale=minf(1.0,minf((view_size.x-24.0)/MENU_SIZE.x,(view_size.y-24.0)/MENU_SIZE.y))
	fit_scale=maxf(0.35,fit_scale)
	menu_panel.scale=Vector2.ONE*fit_scale
	menu_panel.position=Vector2(minf(0.055*view_size.x,(view_size.x-MENU_SIZE.x*fit_scale)*0.5),(view_size.y-MENU_SIZE.y*fit_scale)*0.5)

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
		if value.contains(".") and not value.contains(":") and not value.begins_with("127.") and not value.begins_with("169.254."):
			if not ips.has(value): ips.append(value)
	ips.sort_custom(func(a,b): return private_ipv4_rank(a)<private_ipv4_rank(b))
	return ", ".join(ips) if not ips.is_empty() else "NO LAN IP"

func select_map(id: String) -> bool:
	if not Catalog.IDS.has(id) or joined: return false
	if arena.map_id!=id and not arena.load_map(id): return false
	var extent=float(arena.map_data["extent"])
	preview_camera.position=Vector3(extent*0.56,extent*0.38,extent*0.72)
	if id=="relay_cay":
		preview_camera.position=Vector3(-19,9,21)
		preview_camera.look_at(Vector3(-12,3,-11))
	else:
		preview_camera.look_at(Vector3.ZERO)
	if is_instance_valid(map_select): map_select.select(Catalog.IDS.find(id))
	if is_instance_valid(map_description): map_description.text=str(arena.map_data["description"])
	return true

func start_operation() -> bool:
	end_session("")
	if not select_map("relay_cay"): return false
	operation=Operation.new()
	training=true
	hosting=true
	mode=0
	add_player(1,0,0)
	operation.start(arena)
	enter_game()
	host_label.text="Use the sight to tag guards. Hold position at the radio."
	return true

func finish_operation() -> void:
	sfx.play_cue("finish")
	hud.hide()
	debrief.show()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	gun.hide()
	var result="Stealth" if not operation.detected else "Contact"
	summary.text="Relay Cay    /    %s    /    %d s\nGuards down  %d     •     Respawns  %d" % [result,roundi(operation.extracted_time),players[1].score,players[1].deaths]

func start_training(id: String="") -> bool:
	end_session("")
	if not id.is_empty() and not select_map(id): return false
	training=true
	hosting=true
	mode=0
	add_player(1,0,0)
	players[1].inventory=Arms.ALL
	var line_z=22 if arena.map_id=="relay_cay" else -12
	players[1].position=Vector3(0,0.05,line_z+7)
	yaw=0
	for i in range(5):
		var target=arena.box_at(Vector3(-6+i*3,1.0,line_z),Vector3(0.9,1.65,0.4),arena.mat(Color("#dc6433")),true)
		Visuals.box(target,Vector3(0,0.32,0.21),Vector3(0.55,0.7,0.025),arena.mat(Color("#fff0b0")))
		Visuals.box(target,Vector3(0,0.32,0.23),Vector3(0.28,0.28,0.025),arena.mat(Color("#bd432a")))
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
	for i in range(10):
		ip=ip.replace("۰۱۲۳۴۵۶۷۸۹"[i],str(i)).replace("٠١٢٣٤٥٦٧٨٩"[i],str(i))
	ip=ip.replace("٫",".")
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
	last_inventory=Arms.ALL if training and operation==null else Arms.START
	if not training or operation!=null:
		supplies=Supplies.new()
		arena.add_child(supplies)
		supplies.setup(arena.map_id)
	gun.change(Arms.RIFLE,true)
	gun.show()
	if players.has(local_id()):
		camera.position=players[local_id()].position+Vector3.UP*1.6
	camera.rotation=Vector3(pitch,yaw,0)
	if not touch.touch_enabled:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	host_label.text=str(arena.map_data["name"]).to_upper()+"   •   "+("TRAINING" if training else (("HOST  "+host_ips()+"  •  UDP "+str(PORT)) if hosting else "CLIENT   •   "+MODES[mode]))
	if training and operation==null:
		host_label.text+="   •   "+("Tap the two arrows to switch weapons." if touch.touch_enabled else "Press Q to switch weapons.")

func request_exit() -> void:
	if leaving: return
	if joined and not hosting and not leaving:
		leaving=true
		leave_timeout=0.0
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
	if supplies!=null:
		supplies.hide()
		supplies.queue_free()
		supplies=null
	if operation!=null:
		operation.clear()
		operation=null
	debrief.hide()
	aiming=false
	camera.fov=83
	flash=0
	prior_hp=100
	loading=false
	action_latch.fill(false)
	tick=0
	send_tick=0
	waiting=false
	leaving=false
	leave_queue.clear()
	joined=false
	hosting=false
	training=false
	training_hits=0
	for target in targets:
		target.collision_layer=0
		target.queue_free()
	targets.clear()
	for p in players.values():
		p.collision_layer=0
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
	p.aim_yaw=atan2(p.position.x,p.position.z)
	p.rotation.y=p.aim_yaw
	if id==local_id(): yaw=p.aim_yaw
	players[id]=p
	slots[id]=slot

func remove_player(id: int) -> void:
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
		slots.erase(id)

func next_slot() -> int:
	# Fill opposing teams first, including after a disconnect.
	var groups=[8,4,2][mode]
	var used=slots.values()
	var best=-1
	var least=MAX_PLAYERS
	for i in range(MAX_PLAYERS):
		if i in used: continue
		var count=0
		for slot in used:
			if slot%groups==i%groups: count+=1
		if count<least:
			best=i
			least=count
	return best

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
	var slot=next_slot()
	var team=slot % [8,4,2][mode]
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
func receive_input(movement: Vector2, new_yaw: float, new_pitch: float, fire: bool, jump: bool) -> void:
	if not hosting: return
	if not movement.is_finite() or not is_finite(new_yaw) or not is_finite(new_pitch): return
	apply_input(multiplayer.get_remote_sender_id(),movement,new_yaw,new_pitch,fire,jump)

func apply_input(id: int, movement: Vector2, new_yaw: float, new_pitch: float, fire: bool, jump: bool) -> void:
	if not players.has(id): return
	var p=players[id]
	p.input_move=movement.limit_length()
	p.aim_yaw=wrapf(new_yaw,-PI,PI)
	p.pitch=clampf(new_pitch,-1.45,1.45)
	p.fire_held=fire
	p.jump_held=jump
	p.input_age=0.0

# Send one-shot actions reliably even for touches shorter than a physics tick.
func gear_action(cycle: bool) -> void:
	if not joined or leaving or not hud.visible or not players.has(local_id()): return
	var p=players[local_id()]
	if p.health<=0: return
	if not cycle and p.ammo==Arms.SIZE[p.weapon]:
		touch.notify_player("MAG FULL")
		return
	if hosting: apply_gear(1,cycle)
	else: request_gear.rpc_id(1,cycle)

@rpc("any_peer","call_remote","reliable")
func request_gear(cycle: bool) -> void:
	if hosting and not training:
		apply_gear(multiplayer.get_remote_sender_id(),cycle)

func apply_gear(id: int,cycle: bool) -> void:
	if not players.has(id): return
	if cycle: players[id].cycle()
	else: players[id].reload_magazine()

func _unhandled_input(event: InputEvent) -> void:
	if not joined: return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var speed=0.00094 if aiming else 0.0025
		yaw-=event.relative.x*speed
		pitch=clampf(pitch-event.relative.y*speed,-1.45,1.45)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: request_exit()
			KEY_Q: gear_action(true)
			KEY_R: gear_action(false)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if joined or waiting: request_exit()
		else: get_tree().quit()

func read_input() -> Array:
	aiming=touch.scoped if touch.touch_enabled else Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not touch.touch_enabled: touch.scoped=aiming
	var kind=players[local_id()].weapon if players.has(local_id()) else Arms.RIFLE
	camera.fov=Arms.ZOOM[kind] if aiming else 83
	var look=touch.take_look()
	var speed=0.0038*camera.fov/83.0
	yaw=wrapf(yaw-look.x*speed,-PI,PI)
	pitch=clampf(pitch-look.y*speed,-1.45,1.45)
	var move: Vector2=touch.move
	if not touch.touch_enabled:
		move+=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	return [move.limit_length(),yaw,pitch,touch.take_fire() or (not touch.touch_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)),touch.take_jump() or Input.is_key_pressed(KEY_SPACE)]

func _physics_process(delta: float) -> void:
	if waiting:
		wait_time+=delta
		if wait_time>10: end_session("Connection timed out. Check hotspot and IP.")
	if not joined: return
	if operation!=null and operation.complete: return
	if leaving:
		leave_timeout+=delta
		if leave_timeout>=3.0: end_session("Returned to menu.")
		return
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
		apply_input(1,input[0],input[1],input[2],input[3],input[4])
	else:
		for i in range(2): action_latch[i]=action_latch[i] or input[3+i]
		if send_tick>=0.033:
			receive_input.rpc_id(1,input[0],input[1],input[2],action_latch[0],action_latch[1])
			action_latch.fill(false)
			send_tick=0.0
	if hosting:
		for id in players.keys():
			var p=players[id]
			if p.health<=0:
				p.respawn_time-=delta
				if p.respawn_time<=0:
					p.position=arena.spawn_point(slots[id])
					p.health=100
					p.restock()
					p.velocity=Vector3.ZERO
					p.collision_layer=2
					p.avatar.visible=id!=local_id()
					if id==1:
						yaw=atan2(p.position.x,p.position.z)
						pitch=0
						touch.scoped=false
				continue
			p.simulate(delta)
			if supplies!=null: p.collect(supplies.caches)
			p.animate_stride(delta)
			if p.fire_held and p.input_age<0.65 and p.cooldown<=0 and p.switch_time<=0 and p.reload_time<=0 and p.ammo>0:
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
			player.animate_stride(delta)
	var id=local_id()
	if players.has(id):
		var local=players[id]
		if supplies!=null: supplies.refresh(local,delta)
		if gun.kind!=local.weapon:
			sfx.play_cue("swap")
			if (last_inventory & (1<<local.weapon))==0:
				touch.notify_player("PICKED UP   "+Arms.NAMES[local.weapon])
			else:
				touch.message_time=0
		if gun.kind!=local.weapon or local.reload_time>0 or local.health<=0:
			touch.scoped=false
			aiming=false
			camera.fov=83
		last_inventory=local.inventory
		gun.step(local,aiming,input[0].length()>0.05,delta)
		var desired_camera=local.position+Vector3.UP*1.6
		if hosting or camera.position.distance_to(desired_camera)>8.0:
			camera.position=desired_camera
		else:
			camera.position=camera.position.lerp(desired_camera,minf(delta*18.0,1.0))
		camera.rotation=Vector3(pitch,yaw,0)
		if operation!=null:
			operation.update(self,local,delta)
			if operation.complete: return
		if local.health<prior_hp:
			sfx.play_cue("hurt")
			touch.damage_time=0.35
		if local.reload_time>0 and not loading: sfx.play_cue("load")
		loading=local.reload_time>0
		prior_hp=local.health
		touch.track(camera,operation,delta,local)
		stats.text="HP %03d   |   SCORE %d" % [local.health,local.score]
		if local.health<=0: stats.text+="   RESPAWNING…"
		if operation!=null:
			roster.text="02    /    REACH THE BEACH" if operation.carrying else "01    /    DOWNLOAD DATA"
			roster.text+="\n"+("ALERT   •   Seek cover" if operation.alert_count>0 else "Undetected")
			if operation.carrying: host_label.text="Stay between the orange flags to extract."
		elif training:
			roster.text="TARGET HITS: "+str(training_hits)
		else:
			var team_text="" if mode==0 else "    /    TEAM "+str(local.team+1)
			roster.text="%d / 8 PLAYERS\n%s%s" % [players.size(),MODES[mode],team_text]
	flash=maxf(0,flash-delta)

func damage_local(amount: int) -> void:
	var player=players[1]
	if player.health<=0: return
	player.health=maxi(player.health-amount,0)
	if player.health==0:
		player.deaths+=1
		player.respawn_time=3.0
		player.collision_layer=0

func shoot(p: CharacterBody3D) -> void:
	var confirmed=false
	p.ammo-=1
	p.cooldown=Arms.DELAY[p.weapon]
	var damage=Arms.DAMAGE[p.weapon]
	var eye=p.position+Vector3.UP*1.6
	var direction=Basis(Vector3.UP,p.aim_yaw)*Basis(Vector3.RIGHT,p.pitch)*Vector3.FORWARD
	var query=PhysicsRayQueryParameters3D.create(eye,eye+direction*100,3,[p.get_rid()])
	var hit=arena.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var victim=hit["collider"]
		if operation!=null and operation.hurt(victim,damage):
			confirmed=true
			if victim.health==0: p.score+=1
		elif victim in targets:
			confirmed=true
			training_hits+=1
			p.score+=1
		elif victim in players.values() and victim.health>0 and (mode==0 or victim.team!=p.team):
			confirmed=true
			victim.health=maxi(0,victim.health-damage)
			if victim.health==0:
				p.score+=1
				victim.deaths+=1
				victim.respawn_time=3.0
				victim.collision_layer=0
				victim.avatar.hide()
	if p.peer_id==1:
		shot_feedback(confirmed,p.weapon)
	elif not training and peer_ready(p.peer_id):
		shot_feedback.rpc_id(p.peer_id,confirmed,p.weapon)

@rpc("authority","call_remote","unreliable")
func shot_feedback(confirmed: bool,kind: int) -> void:
	flash=0.055
	gun.recoil=Arms.KICK[kind]
	sfx.play_cue(Arms.SOUNDS[kind])
	if confirmed:
		touch.hit_time=0.16
		sfx.play_cue("hit")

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
		state.append([id,slots[id],p.team,p.position,p.rotation.y,p.health,p.ammo,p.score,p.deaths,maxf(0,p.reload_time),p.weapon,p.inventory,p.pitch])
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
		if id==local_id() and p.health<=0 and int(row[5])>0:
			yaw=atan2(row[3].x,row[3].z)
			pitch=0
			touch.scoped=false
		p.health=row[5]
		p.inventory=row[11]
		if p.weapon!=int(row[10]): p.show_weapon(int(row[10]))
		p.pitch=row[12]
		p.ammo=row[6]
		p.score=row[7]
		p.deaths=row[8]
		p.reload_time=row[9]
		p.avatar.visible=id!=local_id() and p.health>0
	for id in players.keys():
		if not seen.has(id): remove_player(id)
