extends Node
## Verdant Frontier v0.8. Offline operation and host-authoritative LAN.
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
const PROTOCOL = 8
const Front=preload("res://scripts/front.gd")
const Profiles=preload("res://scripts/identities.gd")
const Hotspot=preload("res://scripts/hotspot.gd")
var lookup=Hotspot.new()
const Wire=preload("res://scripts/wire.gd")
const Spawns=preload("res://scripts/respawns.gd")
var outfit:=Profiles.read()
var details=Profiles.read_details(outfit)
var nickname: String=details[0]
var colors: int=details[1]
var handles={}
var sequence:=0
var previous_drive:=Vector2.ZERO
var previous_crouch:=false
var previous_fire:=false
var down_pitch:=0.0
var down_yaw:=0.0
var kick:=Vector2.ZERO
var kick_index:=0
var was_drowned:=false
var refresh_lan:=0.0
const MAX_PLAYERS = 8
const MODES = ["Free for all","Pairs (2 per team)","Squads (4 per team)"]
var arena: Node3D
var camera: Camera3D
var preview_camera: Camera3D
var canvas: CanvasLayer
var menu=Front.new()
var menu_panel: Control
var hud: Control
var touch: Control
var status: Label
var stats: Label
var roster: Label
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
	multiplayer.connection_failed.connect(func(): end_session("اتصال برقرار نشد. نشانی و هات‌اسپات را بررسی کن."))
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
	canvas.add_child(menu)
	menu.mount(self)
	menu_panel=menu.panel
	status=menu.status
	var style=menu.style(Color("#11191b"),Color("#c7973e"))
	style.content_margin_left=28
	style.content_margin_right=28
	style.content_margin_top=20
	style.content_margin_bottom=20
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
	if is_instance_valid(menu): menu.fit()

func private_ipv4_rank(value: String) -> int:
	if value.begins_with("192.168."): return 0
	if value.begins_with("10."): return 1
	if value.begins_with("172."):
		var parts=value.split(".")
		if parts.size()==4 and int(parts[1])>=16 and int(parts[1])<=31: return 2
	return 3

func host_ips() -> String:
	var ips=Hotspot.interfaces()
	ips.sort_custom(func(a,b): return private_ipv4_rank(a)<private_ipv4_rank(b))
	return ", ".join(ips) if not ips.is_empty() else "NO LAN IP"

func host_caption() -> String:
	var ip=host_ips()
	return "HOST  •  "+ip+"    /    "+str(arena.map_data.name).to_upper() if ip!="NO LAN IP" else "HOST  •  Enable hotspot or Wi-Fi. Waiting for IP…"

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
	peer.set_bind_ip("0.0.0.0")
	var result=peer.create_server(port,MAX_PLAYERS-1)
	if result!=OK:
		status.text="ساخت مسابقه ممکن نشد. دوباره تلاش کن."
		return false
	multiplayer.multiplayer_peer=peer
	hosting=true
	mode=clampi(selected,0,2)
	lookup.start(true,port)
	add_player(1,0,0)
	enter_game()
	return true

func search_host(port: int=PORT) -> void:
	if joined or waiting: return
	if lookup.start(false,port):
		status.text="در جست‌وجوی میزبان روی همین شبکه…"
	else:
		status.text="جست‌وجو در دسترس نیست. نشانی میزبان را وارد کن."

func _exit_tree() -> void:
	lookup.stop()

func start_client(ip: String, port: int = PORT) -> bool:
	end_session("")
	for i in range(10):
		ip=ip.replace("۰۱۲۳۴۵۶۷۸۹"[i],str(i)).replace("٠١٢٣٤٥٦٧٨٩"[i],str(i))
	ip=ip.replace("٫",".")
	if not Hotspot.local(ip):
		status.text="نشانی شبکهٔ محلی میزبان را وارد کن."
		return false
	var peer=ENetMultiplayerPeer.new()
	peer.set_bind_ip(Hotspot.bind_for(ip))
	var result=peer.create_client(ip,port)
	if result!=OK:
		status.text="اتصال برقرار نشد. شبکه را بررسی کن."
		return false
	multiplayer.multiplayer_peer=peer
	waiting=true
	menu.busy=true
	wait_time=0
	status.text="در حال اتصال به "+ip+" …"
	return true

func enter_game() -> void:
	waiting=false
	joined=true
	menu.busy=false
	menu.address.release_focus()
	menu.hide()
	hud.show()
	camera.current=true
	last_inventory=Arms.ALL if training and operation==null else Arms.START
	if not training or operation!=null:
		supplies=Supplies.new()
		arena.add_child(supplies)
		supplies.setup(arena.map_id)
	gun.outfit=outfit
	gun.colors=colors
	gun.change(Arms.RIFLE,true)
	gun.show()
	if players.has(local_id()):
		camera.position=players[local_id()].position+Vector3.UP*1.6
	camera.rotation=Vector3(pitch,yaw,0)
	if not touch.touch_enabled:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	host_label.text=str(arena.map_data["name"]).to_upper()+"   •   TRAINING"
	if not training:
		host_label.text=host_caption() if hosting else "CLIENT   •   "+str(arena.map_data.name).to_upper()+"   •   "+MODES[mode]
		refresh_lan=3.0
	if training and operation==null:
		host_label.text+="   •   "+("Tap to jump  /  Hold to crouch or stand" if touch.touch_enabled else "Space to jump  /  C to crouch or stand")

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
	var played=joined
	lookup.stop()
	menu.busy=false
	kick=Vector2.ZERO
	kick_index=0
	was_drowned=false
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
	handles.clear()
	sequence=0
	previous_drive=Vector2.ZERO
	previous_crouch=false
	previous_fire=false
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
	if played: menu.show_page("home")
	if not message.is_empty() and message!="Returned to menu.": status.text=message

func local_id() -> int:
	return 1 if hosting else multiplayer.get_unique_id()

func add_player(id: int, slot: int, team: int, appearance: int=-1, palette: int=-1) -> void:
	if players.has(id): return
	var p=Fighter.new()
	p.name="P_"+str(id)
	arena.add_child(p)
	p.setup(id,team,id==local_id(),hosting,outfit if not Profiles.valid(appearance) else appearance,colors if appearance<0 else palette)
	if id==local_id(): handles[id]=nickname
	p.identify(handles.get(id,Profiles.DEFAULT_NAME))
	if slot<6 and arena.spawn_point(slot).distance_to(Spawns.SITES[arena.map_id][slot])<1.0: p.previous_spawn=slot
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
		handles.erase(id)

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
	hello.rpc_id(1,PROTOCOL | (outfit<<8) | (colors<<16),nickname)

@rpc("any_peer","call_remote","reliable")
func hello(version: int,display_name: String="") -> void:
	if not hosting or training: return
	var id=multiplayer.get_remote_sender_id()
	var skin=(version>>8)&255
	var style=Profiles.look(skin,version>>16)
	if (version & 255)!=PROTOCOL or not Profiles.valid(skin) or players.size()>=MAX_PLAYERS:
		rejected.rpc_id(id,"نسخه‌ها یکسان نیستند یا ظرفیت مسابقه پر است.")
		return
	if players.has(id): return
	var slot=next_slot()
	var team=slot % [8,4,2][mode]
	handles[id]=Profiles.clean(display_name)
	add_player(id,slot,team,skin,style)
	welcome.rpc_id(id,mode,arena.map_id,Catalog.digest(arena.map_id))
	for recipient in players:
		if recipient!=1 and peer_ready(recipient): receive_profiles.rpc_id(recipient,handles)

@rpc("authority","call_remote","reliable")
func receive_profiles(names: Dictionary) -> void:
	if hosting or not joined or names.size()>MAX_PLAYERS: return
	for id in names:
		handles[id]=Profiles.clean(str(names[id]))
		if players.has(id): players[id].identify(handles[id])

@rpc("authority","call_remote","reliable")
func rejected(message: String) -> void:
	end_session(message)

@rpc("authority","call_remote","reliable")
func welcome(match_mode: int, id: String, map_hash: String) -> void:
	if not Catalog.IDS.has(id) or Catalog.digest(id)!=map_hash:
		end_session("نقشه‌ها متفاوت‌اند. نسخهٔ یکسان نصب کن.")
		return
	if not select_map(id):
		end_session("Unable to load host map.")
		return
	mode=match_mode
	enter_game()

@rpc("any_peer","call_remote","unreliable_ordered")
func receive_input(movement: Vector2, new_yaw: float, new_pitch: float, fire: bool, jump: bool, duck: bool, step: int) -> void:
	if not hosting or step<1 or step>2147483647: return
	if not movement.is_finite() or not is_finite(new_yaw) or not is_finite(new_pitch): return
	apply_input(multiplayer.get_remote_sender_id(),movement,new_yaw,new_pitch,fire,jump,duck,step)

func apply_input(id: int, movement: Vector2, new_yaw: float, new_pitch: float, fire: bool, jump: bool, duck:=false, step:=0) -> void:
	if not players.has(id): return
	var p=players[id]
	if p.health<=0 or (id!=1 and step<=p.ack): return
	p.ack=step
	p.applied_ticks=0
	p.set_crouch(duck and not jump)
	p.input_move=movement.limit_length()
	p.aim_yaw=wrapf(new_yaw,-PI,PI)
	p.pitch=clampf(new_pitch,-1.45,1.45)
	# Multiple inputs can arrive in one poll. Preserve short taps until simulation.
	p.fire_pending=p.fire_pending or fire
	p.jump_pending=p.jump_pending or jump
	p.fire_held=fire
	p.jump_held=jump
	p.input_age=0.0

# Send one-shot actions reliably even for touches shorter than a physics tick.
func gear_action(cycle: bool) -> void:
	if not joined or leaving or not hud.visible or not players.has(local_id()): return
	var p=players[local_id()]
	if p.health<=0: return
	if not cycle and p.weapon==Arms.KNIFE: return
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
	if not joined:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: menu.go_back()
		return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var speed=0.00094 if aiming else 0.0025
		yaw-=event.relative.x*speed
		pitch=clampf(pitch-event.relative.y*speed,-1.45,1.45)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: request_exit()
			KEY_Q: gear_action(true)
			KEY_R: gear_action(false)
			KEY_C: touch.crouched=not touch.crouched

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if joined: request_exit()
		elif menu.page!="home": menu.go_back()
		else: get_tree().quit()

func read_input() -> Array:
	aiming=touch.scoped if touch.touch_enabled else Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not touch.touch_enabled: touch.scoped=aiming
	var kind=players[local_id()].weapon if players.has(local_id()) else Arms.RIFLE
	if kind==Arms.KNIFE:
		aiming=false
		touch.scoped=false
	camera.fov=Arms.ZOOM[kind] if aiming else 83
	var look=touch.take_look()
	var speed=0.0038*camera.fov/83.0
	yaw=wrapf(yaw-look.x*speed,-PI,PI)
	pitch=clampf(pitch-look.y*speed,-1.45,1.45)
	var move: Vector2=touch.move
	kick=kick.lerp(Vector2.ZERO,1.0-exp(-get_physics_process_delta_time()*6.0))
	if not touch.touch_enabled:
		move+=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	var jump=touch.take_jump() or Input.is_key_pressed(KEY_SPACE)
	if jump: touch.crouched=false
	return [move.limit_length(),yaw+kick.x,clampf(pitch+kick.y,-1.45,1.45),touch.take_fire() or (not touch.touch_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)),jump,touch.crouched]

func _physics_process(delta: float) -> void:
	if hosting and not training and joined and players.size()==1:
		refresh_lan-=delta
		if refresh_lan<=0:
			refresh_lan=3.0
			host_label.text=host_caption()
	if lookup.socket!=null:
		lookup.available=players.size()<MAX_PLAYERS
		var response=lookup.poll(delta)
		if response!="":
			var endpoint=lookup.port-1
			lookup.stop()
			if response=="timeout": status.text="میزبان پیدا نشد. نشانی بالای صفحهٔ میزبان را وارد کن."
			elif response=="full": status.text="ظرفیت مسابقه تکمیل است."
			else:
				menu.address.text=response
				start_client(response,endpoint)
	if waiting:
		wait_time+=delta
		if wait_time>10: end_session("مهلت اتصال تمام شد. شبکه و نشانی را بررسی کن.")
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
		apply_input(1,input[0],input[1],input[2],input[3],input[4],input[5])
	else:
		sequence+=1
		var me=players.get(local_id())
		if me and me.health>0:
			me.set_crouch(input[5])
			me.predict(sequence,input[0],input[1],input[4],delta)
		var changed=input[0].distance_squared_to(previous_drive)>0.09 or previous_fire!=input[3] or input[4] or input[5]!=previous_crouch
		if send_tick>=0.033 or changed:
			receive_input.rpc_id(1,input[0],input[1],input[2],input[3],input[4],input[5],sequence)
			previous_drive=input[0]
			previous_fire=input[3]
			previous_crouch=input[5]
			send_tick=0.0
	if hosting:
		for id in players.keys():
			var p=players[id]
			if p.health<=0:
				p.collapse(delta,true)
				p.respawn_time-=delta
				if p.respawn_time<=0:
					p.position=Spawns.pick(self,p)
					p.aim_yaw=atan2(p.position.x,p.position.z)
					p.rotation.y=p.aim_yaw
					p.pitch=0
					p.ack=0
					p.health=100
					p.restock()
					p.velocity=Vector3.ZERO
					p.collision_layer=2
					p.avatar.visible=id!=local_id()
					if id==1:
						yaw=atan2(p.position.x,p.position.z)
						pitch=0
						kick=Vector2.ZERO
						touch.reset()
				continue
			p.simulate(delta)
			if arena.submerged(p.position):
				p.deaths+=1
				p.down(true)
				continue
			if supplies!=null: p.collect(supplies.caches)
			p.animate_stride(delta)
			if (p.fire_held or p.fire_pending) and p.input_age<0.24 and p.cooldown<=0 and p.switch_time<=0 and p.reload_time<=0 and (p.ammo>0 or p.weapon==Arms.KNIFE):
				shoot(p)
			p.fire_pending=false
		tick+=delta
		if tick>=0.033 and not training and players.size()>1:
			tick=0
			var state=make_snapshot()
			for recipient in players.keys():
				if recipient!=1 and peer_ready(recipient):
					snapshot.rpc_id(recipient,state)
	else:
		for player in players.values():
			if not player.local_view: player.interpolate_snapshot(delta)
			if player.health<=0: player.collapse(delta,false)
			else: player.animate_stride(delta)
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
		if local.health<=0:
			if not touch.dead:
				touch.reset()
				down_yaw=yaw
				down_pitch=pitch
			touch.dead=true
			var drop=smoothstep(0.0,0.48,local.elapsed_death)
			camera.position=local.position+Vector3.UP*lerpf(local.eye_height,0.19,drop)
			camera.rotation=Vector3(lerpf(down_pitch,0.065,drop),down_yaw,drop*1.21)
		else:
			camera.position=local.position+local.adjustment+Vector3.UP*local.eye_height
			camera.rotation=Vector3(clampf(pitch+kick.y,-1.45,1.45),yaw+kick.x,kick.x*0.55)
		if local.drowned and not was_drowned:
			sfx.play_cue("splash")
		was_drowned=local.drowned
		touch.underwater=local.drowned
		if operation!=null:
			operation.update(self,local,delta)
			if operation.complete: return
		if local.health<prior_hp:
			sfx.play_cue("hurt")
			if not local.drowned: touch.warn(local.incoming)
		if local.reload_time>0 and not loading: sfx.play_cue("load")
		loading=local.reload_time>0
		prior_hp=local.health
		touch.track(camera,operation,delta,local)
		stats.text="HP %03d   |   SCORE %d" % [local.health,local.score]
		if local.health<=0: stats.text="DROWNED   /   RESPAWNING…" if local.drowned else "RESPAWNING…"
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

func damage_local(amount: int,from_world: Vector3=Vector3.INF) -> void:
	var player=players[1]
	if player.health<=0: return
	if from_world.is_finite(): player.note_source(from_world)
	player.health=maxi(player.health-amount,0)
	if player.health==0:
		player.deaths+=1
		player.down()

func shoot(p: CharacterBody3D) -> void:
	var confirmed=false
	var melee=p.weapon==Arms.KNIFE
	if not melee: p.ammo-=1
	if not p.local_view: p.play_attack()
	p.cooldown=Arms.DELAY[p.weapon]
	var damage=Arms.DAMAGE[p.weapon]
	var eye=p.position+Vector3.UP*p.eye_height
	var direction=Basis(Vector3.UP,p.aim_yaw)*Basis(Vector3.RIGHT,p.pitch)*Vector3.FORWARD
	var reach=Arms.REACH if melee else 100.0
	var space=arena.get_world_3d().direct_space_state
	var query=PhysicsRayQueryParameters3D.create(eye,eye+direction*reach,3,[p.get_rid()])
	var hit=space.intersect_ray(query)
	if melee and hit.is_empty():
		# A short arc bounded by solid geometry. At most one target per swing.
		for bias in [-0.16,0.16,-0.31,0.31]:
			query.to=eye+direction.rotated(Vector3.UP,bias)*reach
			var candidate=space.intersect_ray(query)
			if not candidate.is_empty() and (candidate.collider is CharacterBody3D or candidate.collider in targets):
				hit=candidate
				break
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
			victim.note_source(p.position)
			victim.health=maxi(0,victim.health-damage)
			if victim.health==0:
				p.score+=1
				victim.deaths+=1
				victim.down()
	if p.peer_id==1:
		shot_feedback(confirmed,p.weapon)
	elif not training and peer_ready(p.peer_id):
		shot_feedback.rpc_id(p.peer_id,confirmed,p.weapon)
	if not training:
		p.reports+=1
		if p.peer_id!=1: sfx.distant(eye,p.weapon)

@rpc("authority","call_remote","unreliable")
func shot_feedback(confirmed: bool,kind: int) -> void:
	flash=0.0 if kind==Arms.KNIFE else 0.055
	kick_index+=1
	var bump: float=[0.034,0.049,0.027,0.077,0.0][kind]
	if aiming: bump*=0.59
	kick.x=clampf(kick.x+sin(kick_index*2.35)*bump*0.32,-0.035,0.035)
	kick.y=minf(kick.y+bump,0.107)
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

func make_snapshot() -> PackedByteArray:
	return Wire.encode(players,slots)

@rpc("authority","call_remote","unreliable_ordered")
func snapshot(state: PackedByteArray) -> void:
	if hosting or not joined or state.size()%Wire.STRIDE!=0 or state.size()>MAX_PLAYERS*Wire.STRIDE: return
	var seen=[]
	var self_id=local_id()
	for i in range(0,state.size(),Wire.STRIDE):
		var id=state.decode_u32(i)
		var hp=state[i+37]
		var weapon=state[i+39]&7
		if weapon>=Arms.NAMES.size(): return
		var place=state[i+36]
		var position=Vector3(state.decode_float(i+8),state.decode_float(i+12),state.decode_float(i+16))
		var heading=state.decode_s16(i+20)*0.0001
		var speed=Vector3(state.decode_s16(i+24),state.decode_s16(i+26),state.decode_s16(i+28))*0.01
		var deaths=state.decode_u16(i+32)
		var skin=state[i+40]&7
		if not Profiles.valid(skin) or not position.is_finite(): return
		seen.append(id)
		add_player(id,place&7,place>>3,skin,state[i+41]|((state[i+40]&8)<<5))
		var p=players[id]
		var respawn=hp>0 and (p.health<=0 or p.deaths!=deaths)
		if respawn:
			p.restock()
			p.snapshot_ready=false
			if id==self_id:
				yaw=heading
				pitch=0
				kick=Vector2.ZERO
				touch.reset()
		if hp==0 and p.health>0: p.down((state[i+42]&1)!=0)
		if id==self_id:
			p.reconcile(position,heading,speed.y,state.decode_u32(i+4))
		else:
			if p.snapshot_ready and p.reports!=state[i+43]:
				sfx.distant(position+Vector3.UP*p.eye_height,weapon)
				if hp>0: p.play_attack()
			p.set_crouch((state[i+42]&2)!=0)
			p.remote_speed=speed
			p.apply_snapshot(position,heading)
		p.reports=state[i+43]
		p.health=hp
		p.incoming=state[i+44]*(TAU/256.0)
		p.inventory=state[i+39]>>3
		if p.weapon!=weapon: p.show_weapon(weapon)
		p.pitch=state.decode_s16(i+22)*0.0001
		p.ammo=state[i+38]
		p.score=state.decode_u16(i+30)
		p.deaths=deaths
		p.reload_time=state.decode_u16(i+34)*0.001
	for id in players.keys():
		if not seen.has(id): remove_player(id)
