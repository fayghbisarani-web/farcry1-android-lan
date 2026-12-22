extends SceneTree
var game
var failed=false

func check(ok: bool,what: String) -> void:
	if not ok:
		push_error(what)
		failed=true

func frames(n:=2):
	for _i in range(n): await physics_frame

func _initialize(): call_deferred("run")

func run():
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	await frames()
	var profile=game.Profiles
	var path="user://scout-test.cfg"
	var menu=game.menu
	check(profile.clean(" ")=="LAYEQ_8888","blank name returns to the requested default")
	menu.profile_path=path
	menu.show_page("character")
	for i in range(8):
		menu.buttons["outfit"+str(i)].pressed.emit()
		await frames()
		check(menu.selected==i and menu.hat_id==i and menu.style_code==profile.pack(0,i,0),"base clothing and headgear "+str(i))
		check(menu.model.get_node("Upper").mesh.surface_get_array_len(0)>500,"real upper body")
		menu.pick("cloth",i%6+1)
		menu.pick("tint",6)
		check(menu.style_code==profile.pack(i%6+1,i,6),"independent dyes")
		menu.spin_hat(1)
		check(menu.hat_id==(i+1)%8,"hat selection wraps")
		await frames()
	menu.reset_color()
	menu.pick("cloth",6)
	menu.pick("tint",6)
	menu.handle.text="لایق"
	menu.zoom_model()
	for j in range(5):
		menu.examine()
		check(menu.inspect_arm==j and menu.model.get_child(0).has_node("Receiver"),"inspect weapon "+str(j))
		await frames()
	menu.save_choice()
	check(profile.read_details(7,path)==["لایق",profile.pack(6,7,6)],"last outfit persists")
	DirAccess.remove_absolute(path)
	game.touch.touch_enabled=true
	game.start_operation()
	await frames()
	var me=game.players[1]
	var guard=game.operation.guards[0].body
	var hud=game.touch
	for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		me.note_source(me.position+Vector3(axis.x,0,axis.y))
		hud.warn(me.incoming)
		check(hud.direction_edge(0.0)==axis and hud.direction_edge(PI)==-axis,"relative edge "+str(axis))
	me.position=Vector3(0,0.05,14)
	guard.position=Vector3(0,0.05,9)
	guard.rotation.y=PI
	game.yaw=0
	var fired=false
	var moving=false
	var detected_hit=false
	for i in range(80):
		await physics_frame
		if me.health<100 and hud.damage_time>0 and hud.edge==Vector2.UP: detected_hit=true
		if guard.impulse>0:
			fired=fired or (guard.carried.rotation.x>0.015 and guard.attack_flash.visible)
			moving=moving or guard.velocity.length()>0.16
	check(fired and moving,"guard steps and fires with visible kick")
	check(detected_hit,"frontal guard hit")
	me.equip(game.Arms.KNIFE)
	await frames(20)
	me.aim_yaw=0
	me.pitch=0
	guard.position=Vector3(0,0.05,10)
	game.shoot(me)
	check(guard.health==50,"knife has no ranged effect")
	guard.position=Vector3(0,0.05,12.6)
	await frames(2)
	me.cooldown=0
	game.shoot(me)
	print("melee ",guard.health," HP ",guard.position," vs ",me.position," aiming ",me.aim_yaw," ",me.pitch," item ",me.weapon," score ",me.score)
	check(guard.health==0 and me.score==1 and me.ammo==0,"close melee hit")
	me.position=Vector3(0,0.05,14.0)
	game.arena.box_at(Vector3(0,1.0,13.25),Vector3(2,2,0.12),game.arena.rock,true)
	var other=game.operation.guards[1].body
	other.position=Vector3(0,0.05,12.5)
	await frames(2)
	me.cooldown=0
	game.shoot(me)
	check(other.health==50,"cover blocks damage")
	var state=game.make_snapshot()
	check(state.size()==game.Wire.STRIDE and (state[39]&7)==4 and (state[39]>>3)==game.Arms.START,"encoded knife and inventory")
	check((state[40]&7)==7 and (state[41]|((state[40]&8)<<5))==profile.pack(6,7,6),"encoded ninth style bit")
	game.end_session("")
	print("FAIL scouts" if failed else "PASS scouts, five weapons, hit directions, moving guards and melee")
	quit(1 if failed else 0)
