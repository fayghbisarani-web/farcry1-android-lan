extends SceneTree
## Usage: godot --headless --path . --script tests/smoke.gd -- offline|host|client [port]
const MAIN = preload("res://main.tscn")
const FIGHTER = preload("res://scripts/fighter.gd")
var game
var failed := false

func _initialize() -> void:
	call_deferred("run")

func require(condition: bool, message: String) -> void:
	if not condition:
		failed=true
		push_error(message)

func run() -> void:
	var args=OS.get_cmdline_user_args()
	var kind=args[0] if not args.is_empty() else "offline"
	var port=int(args[1]) if args.size()>1 else 27901
	var match_mode=int(args[2]) if args.size()>2 else 2
	var map_id=args[3] if args.size()>3 else "tidal_watch"
	game=MAIN.instantiate()
	root.add_child(game)
	await process_frame
	var panel: Control=game.menu.get_node("MainMenuPanel")
	var panel_rect=panel.get_global_rect()
	var screen_size=game.get_viewport().get_visible_rect().size
	require(panel.layout_direction==Control.LAYOUT_DIRECTION_LTR,"menu direction locked to LTR")
	require(panel_rect.position.x>=0 and panel_rect.position.y>=0,"menu starts on screen")
	require(panel_rect.end.x<=screen_size.x and panel_rect.end.y<=screen_size.y,"menu fits viewport")
	if kind=="offline":
		var original_size=root.size
		root.size=Vector2i(800,480)
		await process_frame
		game.fit_menu()
		panel_rect=panel.get_global_rect()
		screen_size=game.get_viewport().get_visible_rect().size
		require(panel_rect.position.x>=0 and panel_rect.position.y>=0,"small-screen menu starts on screen")
		require(panel_rect.end.x<=screen_size.x+1 and panel_rect.end.y<=screen_size.y+1,"small-screen menu fits viewport")
		root.size=original_size
		await process_frame
		game.fit_menu()
		game.touch.touch_enabled=true
		var hidden_press=InputEventScreenTouch.new()
		hidden_press.index=9
		hidden_press.position=Vector2(100,400)
		hidden_press.pressed=true
		game.touch._input(hidden_press)
		require(game.touch.move_id==-1,"hidden touch HUD ignores menu input")
		game.touch.touch_enabled=false
		require(game.start_training(),"training start")
		await physics_frame
		require(game.players.size()==1,"training player count")
		var p=game.players[1]
		await physics_frame
		await physics_frame
		game.shoot(p)
		require(p.position.z>game.targets[2].position.z and is_zero_approx(p.aim_yaw),"start facing targets")
		require(p.ammo==23,"ammo consumed")
		require(game.training_hits==1,"training target hit")
		var touch=game.touch
		touch.touch_enabled=true
		var press=InputEventScreenTouch.new()
		press.index=1
		press.position=Vector2(122,touch.size.y-122)
		press.pressed=true
		touch._input(press)
		var drag=InputEventScreenDrag.new()
		drag.index=1
		drag.position=press.position+Vector2(60,0)
		drag.relative=Vector2(60,0)
		touch._input(drag)
		require(touch.move.x>0.5,"touch joystick")
		press.pressed=false
		touch._input(press)
		require(touch.move==Vector2.ZERO,"touch release")
		press.position=touch.size*Vector2(0.34,0.68)
		press.pressed=true
		touch._input(press)
		drag.position=press.position+drag.relative
		touch._input(drag)
		require(touch.move_id==-1 and touch.take_look()==drag.relative,"former movement strip now turns the camera")
		press.pressed=false
		touch._input(press)
		touch.move=Vector2.ONE
		touch.firing=true
		touch._notification(Control.NOTIFICATION_APPLICATION_FOCUS_OUT)
		require(touch.move==Vector2.ZERO and not touch.firing,"touch resets after focus loss")
		touch.touch_enabled=false
		var ghost=FIGHTER.new()
		root.add_child(ghost)
		ghost.setup(99,0,false,false)
		ghost.apply_snapshot(Vector3(1,0,0),0.25)
		ghost.apply_snapshot(Vector3(2,0,0),0.5)
		ghost.interpolate_snapshot(0.01)
		require(ghost.position.x>1.0 and ghost.position.x<2.0,"network snapshots interpolate")
		ghost.queue_free()
		game.end_session("test")
		require(game.players.is_empty() and not game.joined,"training cleanup")
		require(game.select_map("tidal_watch"),"second map selection")
		require(game.arena.map_id=="tidal_watch","coast loaded")
		require(game.start_training("tidal_watch"),"coastal training")
		await physics_frame
		require(game.players.size()==1,"coast spawn")
		await physics_frame
		game.shoot(game.players[1])
		require(game.training_hits==1,"coastal range lined up")
		game.end_session("test")
		require(game.select_map("green_refuge"),"map switching back")
		game.start_training()
		await physics_frame
		await physics_frame
		game.shoot(game.players[1])
		require(game.training_hits==1,"forest range lined up")
		game.end_session("test")
		await create_timer(0.42).timeout
	elif kind=="host":
		require(game.start_host(match_mode,port,map_id),"host start")
		var deadline=Time.get_ticks_msec()+18000
		while game.players.size()<8 and Time.get_ticks_msec()<deadline:
			await create_timer(0.1).timeout
		require(game.players.size()==8,"eight total players")
		for p in game.players.values():
			if game.slots[p.peer_id]==1: require(p.team!=game.players[1].team,"first guest opposes host")
		var team_limit=1 if match_mode==0 else (2 if match_mode==1 else 4)
		var teams={}
		for p in game.players.values():
			teams[p.team]=teams.get(p.team,0)+1
		require(teams.size()==8/team_limit,"correct team count")
		for count in teams.values(): require(count==team_limit,"balanced teams")
		require(game.arena.map_id==map_id,"host map loaded")
		# Confirm every remote switch on the host as well as on each client.
		var confirmed={}
		var finish_by=Time.get_ticks_msec()+12000
		while game.players.size()>1 and Time.get_ticks_msec()<finish_by:
			for id in game.players:
				if id!=1 and game.players[id].weapon==1 and game.players[id].ammo==12:
					confirmed[id]=true
			await physics_frame
		require(confirmed.size()==7,"host confirmed all seven pistol magazines, got %d"%confirmed.size())
		require(game.players.size()==1,"all clients disconnected cleanly")
		game.end_session("test")
	elif kind=="client":
		require(game.start_client("۱۲۷.۰.۰.۱" if match_mode==1 else "127.0.0.1",port),"client start")
		var deadline=Time.get_ticks_msec()+18000
		while game.players.size()<8 and Time.get_ticks_msec()<deadline:
			await create_timer(0.1).timeout
		require(game.joined,"client handshake")
		require(game.players.size()==8,"client full roster")
		require(game.players.has(game.local_id()),"local avatar snapshot")
		require(game.mode==match_mode,"host mode received")
		require(game.arena.map_id==map_id,"client loaded host map")
		if game.players.has(game.local_id()):
			# Check the replicated state at spawn, before any movement can collect gear.
			var me=game.players[game.local_id()]
			require(me.weapon==0 and me.ammo==24,"initial rifle")
			game.gear_action(true)
			var sent=Time.get_ticks_msec()
			while me.weapon!=1 and Time.get_ticks_msec()-sent<2500:
				await physics_frame
			print("slot ",game.slots[game.local_id()]," gear snapshot after ",Time.get_ticks_msec()-sent," ms, weapon ",me.weapon," rounds ",me.ammo)
			require(me.weapon==1,"client switched to pistol via host")
			require(me.ammo==12,"client received pistol magazine")
			var initial: Vector3=me.position
			game.touch.move=Vector2(1,0)
			var move_by=Time.get_ticks_msec()+2500
			while me.position.distance_to(initial)<=0.5 and Time.get_ticks_msec()<move_by:
				await physics_frame
			game.touch.move=Vector2.ZERO
			require(me.position.distance_to(initial)>0.5,"input replicated through host")
		# Keep the roster intact while slower peers finish loading the map.
		await create_timer(1.6).timeout
		game.request_exit()
		var leave_deadline=Time.get_ticks_msec()+5000
		while game.joined and Time.get_ticks_msec()<leave_deadline:
			await create_timer(0.1).timeout
		require(not game.joined,"graceful exit")
	else:
		require(false,"unknown mode")
	print("FAIL " if failed else "PASS ",kind)
	quit(1 if failed else 0)
