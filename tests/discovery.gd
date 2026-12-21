extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var host=OS.get_cmdline_user_args()[0]=="host"
	game.outfit=1 if host else 3
	game.colors=game.Profiles.pack(4,2,1) if host else game.Profiles.pack(3,0,2)
	game.nickname="سوران" if host else "Guest 42"
	game.menu.show_page("multi")
	if host:
		game.menu.buttons.host.pressed.emit()
		game.menu.buttons.start_host.pressed.emit()
	else:
		game.menu.buttons.client.pressed.emit()
		if "--loopback" in OS.get_cmdline_user_args():
			game.lookup.targets.assign(["127.0.0.1"])
	var until=Time.get_ticks_msec()+12000
	while game.players.size()<2 and Time.get_ticks_msec()<until: await physics_frame
	if game.players.size()!=2:
		print("FAIL discovery ",host," ",game.status.text)
		quit(1)
		return
	var guest=game.players[game.players.keys().filter(func(x):return x!=1)[0]]
	if not host: print("Client entered from discovery address ",game.menu.address.text.is_valid_ip_address())
	var ok=game.players[1].outfit==1 and guest.outfit==3
	while Time.get_ticks_msec()<until and (guest.nickname!="Guest 42" or game.players[1].nickname!="سوران"):
		await physics_frame
	ok=ok and guest.nickname=="Guest 42" and game.players[1].nickname=="سوران"
	ok=ok and guest.colors==game.Profiles.pack(3,0,2) and game.players[1].colors==game.Profiles.pack(4,2,1)
	if not host: game.touch.crouched=true
	while not guest.crouched and Time.get_ticks_msec()<until: await physics_frame
	ok=ok and guest.crouched and guest.capsule.shape.height<1.3
	print("Profile, seat, names: ",ok)
	if not host: ok=ok and game.menu.address.text.is_valid_ip_address()
	if host: guest.position=Vector3(43.4,-1.92,12)
	while not guest.drowned and Time.get_ticks_msec()<until: await physics_frame
	ok=ok and guest.drowned and guest.health==0
	while guest.drowned and Time.get_ticks_msec()<until: await physics_frame
	ok=ok and guest.health==100 and guest.deaths==1 and guest.outfit==3
	print("PASS discovery" if ok else "FAIL discovery", " host=",host," outfit and water replicated")
	if host: await create_timer(0.5).timeout
	game.end_session("done")
	quit(0 if ok else 1)
