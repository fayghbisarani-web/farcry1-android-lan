extends SceneTree
## Usage: godot --headless --path . --script tests/smoke.gd -- offline|host|client [port]
const MAIN = preload("res://main.tscn")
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
	game=MAIN.instantiate()
	root.add_child(game)
	await process_frame
	if kind=="offline":
		require(game.start_training(),"training start")
		await physics_frame
		require(game.players.size()==1,"training player count")
		var p=game.players[1]
		p.position=Vector3(0,0.05,-5)
		p.aim_yaw=0
		p.pitch=0
		await physics_frame
		await physics_frame
		game.shoot(p)
		require(p.ammo==23,"ammo consumed")
		require(game.training_hits==1,"training target hit")
		var touch=game.touch
		touch.touch_enabled=true
		var press=InputEventScreenTouch.new()
		press.index=1
		press.position=Vector2(110,500)
		press.pressed=true
		touch._input(press)
		var drag=InputEventScreenDrag.new()
		drag.index=1
		drag.position=Vector2(170,500)
		drag.relative=Vector2(60,0)
		touch._input(drag)
		require(touch.move.x>0.5,"touch joystick")
		press.pressed=false
		touch._input(press)
		require(touch.move==Vector2.ZERO,"touch release")
		touch.touch_enabled=false
		game.end_session("test")
		require(game.players.is_empty() and not game.joined,"training cleanup")
	elif kind=="host":
		require(game.start_host(2,port),"host start")
		var deadline=Time.get_ticks_msec()+18000
		while game.players.size()<8 and Time.get_ticks_msec()<deadline:
			await create_timer(0.1).timeout
		require(game.players.size()==8,"eight total players")
		var teams=[0,0]
		for p in game.players.values():
			require(p.team==0 or p.team==1,"valid squad")
			if p.team==0 or p.team==1: teams[p.team]+=1
		require(teams==[4,4],"balanced full teams")
		# Allow every client to receive and inspect the full roster.
		await create_timer(5.0).timeout
		require(game.players.size()==1,"all clients disconnected cleanly")
		game.end_session("test")
	elif kind=="client":
		require(game.start_client("127.0.0.1",port),"client start")
		var deadline=Time.get_ticks_msec()+18000
		while game.players.size()<8 and Time.get_ticks_msec()<deadline:
			await create_timer(0.1).timeout
		require(game.joined,"client handshake")
		require(game.players.size()==8,"client full roster")
		require(game.players.has(game.local_id()),"local avatar snapshot")
		require(game.mode==2,"host mode received")
		if game.players.has(game.local_id()):
			var initial: Vector3=game.players[game.local_id()].position
			game.touch.move=Vector2(1,0)
			await create_timer(0.7).timeout
			game.touch.move=Vector2.ZERO
			require(game.players[game.local_id()].position.distance_to(initial)>0.5,"input replicated through host")
		await create_timer(0.5).timeout
		game.request_exit()
		var leave_deadline=Time.get_ticks_msec()+5000
		while game.joined and Time.get_ticks_msec()<leave_deadline:
			await create_timer(0.1).timeout
		require(not game.joined,"graceful exit")
	else:
		require(false,"unknown mode")
	print("FAIL " if failed else "PASS ",kind)
	quit(1 if failed else 0)
