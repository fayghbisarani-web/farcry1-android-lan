extends SceneTree
var game
var failed=false

func _initialize():
	call_deferred("run")

func check(value: bool,reason: String):
	if not value:
		push_error(reason)
		failed=true

func frames(n:=2):
	for i in range(n): await physics_frame

func tap(id: String):
	var rect=game.menu.buttons[id].get_global_rect()
	check(root.get_visible_rect().encloses(rect),"control clipped "+id)
	for down in [true,false]:
		var click=InputEventMouseButton.new()
		click.position=rect.get_center()
		click.global_position=click.position
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=down
		root.push_input(click,true)
		await frames()

func run():
	TranslationServer.set_locale("fa")
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(4)
	game.menu.profile_path="user://front-test.cfg"
	for dims in [Vector2i(1280,720),Vector2i(2400,1080),Vector2i(800,480),Vector2i(1280,960)]:
		root.size=dims
		await frames(3)
		game.fit_menu()
		await tap("multi")
		check(game.menu.page=="multi","opened multiplayer at "+str(dims))
		if failed: quit(1);return
		await tap("client")
		check(game.menu.page=="client" and game.lookup.socket!=null,"search opened")
		game.menu.address.text="not an address"
		await tap("manual")
		check(not game.waiting and not game.status.text.is_empty(),"invalid address feedback")
		await tap("scan")
		check(game.lookup.socket!=null,"discovery retry")
		await tap("back")
		check(game.lookup.socket==null,"cancel search")
		await tap("host")
		await tap("mode2")
		await tap("map1")
		check(game.menu.mode_index==2 and game.menu.map_index==1,"host selections")
		await tap("back")
		await tap("back")
		await tap("character")
		await tap("outfit2")
		await tap("save")
		check(game.outfit==2 and game.menu.P.read(game.menu.profile_path)==2,"outfit saved")
		await tap("profile")
		await tap("back")
		await tap("play")
		check(game.menu.page=="play","offline picker")
		await tap("back")
		print("PASS controls ",dims)
	DirAccess.remove_absolute(game.menu.profile_path)
	await tap("play")
	await tap("train")
	check(game.training and game.arena.map_id=="green_refuge" and game.players[1].outfit==2,"practice with selected gear")
	var me=game.players[1]
	game.shoot(me)
	await frames(2)
	check(game.kick.y>0.01 and game.camera.rotation.x>0.01,"visible recoil")
	await frames(60)
	check(game.kick.length()<0.001,"recoil recovery")
	for arm in game.Arms.SOUNDS:
		var snd=game.sfx.voices[arm].stream
		check(snd.mix_rate==44100 and snd.data.size()>36000,"audio "+arm)
	for map in ["relay_cay","tidal_watch"]:
		game.start_training(map)
		await frames()
		me=game.players[1]
		me.position=Vector3(0,0.05,game.arena.map_data.extent-1)
		game.touch.move=Vector2(0,1)
		game.touch.jumping=true
		await frames(68)
		game.touch.move=Vector2.ZERO
		game.touch.jumping=false
		check(me.drowned and me.health==0 and me.deaths==1 and game.touch.underwater,"entered deep water "+map+" "+str(me.position))
		await frames(200)
		check(me.health==100 and not me.drowned and me.deaths==1 and me.position.y>=-0.1,"respawn "+map)
	game.end_session("")
	print("FAIL front" if failed else "PASS front, recoil and water")
	quit(1 if failed else 0)
