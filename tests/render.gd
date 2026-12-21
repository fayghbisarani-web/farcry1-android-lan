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
	game.menu.choose(2)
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
	game.start_operation()
	game.players[1].position=Vector3(0,0.05,12.5)
	game.operation.guards[0].body.position=Vector3(0,0.05,9)
	game.operation.guards[0].body.rotation.y=PI
	game.pitch=-0.16
	game.touch.scoped=true
	await capture("guard")
	game.end_session("test")
	quit(1 if failed else 0)
