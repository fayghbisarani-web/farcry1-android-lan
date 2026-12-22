extends SceneTree
# Desktop GL visual diagnostics. Run with xvfb-run on Linux CI.
var game
var failed=false

func _initialize() -> void:
	call_deferred("run")

func capture(label: String) -> void:
	for i in range(3): await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	if image==null or image.is_empty() or image.save_png("res://build/"+label+".png")!=OK:
		push_error("Unable to capture "+label)
		failed=true
	else:
		print("Rendered ",label," ",image.get_size())

func run() -> void:
	TranslationServer.set_locale("fa")
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	await capture("menu")
	for screen in ["multi","host","client","play","character"]:
		game.menu.show_page(screen)
		await capture(screen)
	game.menu.zoom_model()
	for k in range(8):
		game.menu.choose(k)
		await capture("scout"+str(k))
	for k in range(5):
		game.menu.examine()
		await capture("falcon"+str(k))
	game.menu.choose(2)
	game.menu.handle.text="لایق ۸۸۸۸"
	game.menu.pick("hat",3)
	game.menu.pick("cloth",3)
	game.menu.pick("tint",4)
	await capture("hood")
	game.menu.show_page("home")
	if not root.get_visible_rect().encloses(game.menu_panel.get_global_rect()):
		push_error("Menu off-screen")
		failed=true
	game.touch.touch_enabled=true
	game.start_operation()
	await capture("patrol")
	game.camera.fov=83
	game.pitch=-0.08
	await capture("road")
	game.pitch=0
	var player=game.players[1]
	var guard=game.operation.guards[0].body
	game.yaw=atan2(player.position.x-guard.position.x,player.position.z-guard.position.z)
	game.touch.scoped=true
	await capture("scope")
	game.touch.reset()
	player.position=Vector3(-14,3.05,4)
	game.yaw=-0.76
	game.pitch=-0.14
	await capture("ridge")
	game.start_training()
	for i in range(4):
		if i>0: game.gear_action(true)
		game.players[1].switch_time=0
		await physics_frame
		await physics_frame
		game.gun.draw_time=0
		await capture(["rifle","pistol","lmg","sniper"][i])
	game.touch.scoped=true
	await capture("zoom")
	game.shoot(game.players[1])
	game.gear_action(false)
	game.players[1].reload_time*=0.62
	await capture("reload")
	game.players[1].switch_time=0
	game.gear_action(true)
	for _frame in range(20): await physics_frame
	await capture("knife")
	game.shoot(game.players[1])
	for _frame in range(8): await physics_frame
	await capture("slash")
	game.start_operation()
	game.players[1].position=Vector3(0,0.05,12.5)
	game.operation.guards[0].body.position=Vector3(0,0.05,9)
	game.operation.guards[0].body.rotation.y=PI
	game.pitch=-0.16
	game.touch.scoped=true
	await capture("guard")
	game.operation.guards[0].body.play_attack()
	game.touch.warn(PI/2)
	await capture("right_warning")
	game.touch.reset()
	game.operation.hurt(game.operation.guards[0].body,100)
	game.operation.guards[0].body.elapsed_death=0.68
	game.players[1].position=Vector3(2.4,0.05,10.36)
	game.yaw=1.416
	game.pitch=-0.44
	await capture("fallen")
	game.start_training("relay_cay")
	game.players[1].position=Vector3(18,0.06,17.2)
	game.pitch=0.28
	await capture("stairs")
	game.players[1].position=Vector3(18,6.03,2)
	game.players[1].equip(3)
	game.touch.crouched=true
	game.players[1].duck=1.0
	game.pitch=-0.165
	game.yaw=1.19
	for i in range(2): await physics_frame
	game.gun.draw_time=0
	await capture("perch")
	game.end_session("")
	for map in ["green_refuge","tidal_watch"]:
		game.start_host(0,29176,map)
		await capture(map)
		game.players[1].position=Vector3(0,0.06,3.8) if map=="green_refuge" else Vector3(0,0.06,9.3)
		game.yaw=0.0 if map=="green_refuge" else PI-0.44
		game.pitch=0.10 if map=="tidal_watch" else 0.045
		await capture(map+"_landmark")
		game.end_session("")
	game.end_session("test")
	quit(1 if failed else 0)
