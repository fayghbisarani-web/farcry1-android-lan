extends SceneTree
# Desktop GL visual diagnostics. Run with xvfb-run on Linux CI.
var game
var failed=false

func _initialize() -> void:
	call_deferred("run")

func capture(label: String) -> void:
	for i in range(5): await RenderingServer.frame_post_draw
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
	if not root.get_visible_rect().encloses(game.menu_panel.get_global_rect()):
		push_error("Menu off-screen")
		failed=true
	game.touch.touch_enabled=true
	game.start_operation()
	await capture("patrol")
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
	game.end_session("test")
	quit(1 if failed else 0)
