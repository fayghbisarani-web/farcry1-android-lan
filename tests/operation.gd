extends SceneTree
# Automated offline checks. Run with --fixed-fps 60.
const MAIN=preload("res://main.tscn")
var game
var failed=false

func check(ok: bool,reason: String) -> void:
	if not ok:
		failed=true
		push_error(reason)

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in range(count): await physics_frame

func run() -> void:
	TranslationServer.set_locale("fa")
	game=MAIN.instantiate()
	root.add_child(game)
	await frames(5)
	var panel=game.menu_panel
	print("Menu ",panel.get_global_rect()," viewport ",root.get_visible_rect())
	check(root.get_visible_rect().encloses(panel.get_global_rect()),"menu within RTL viewport")
	game.touch.touch_enabled=true
	check(game.start_operation(),"solo start")
	await frames(3)
	var op=game.operation
	var p=game.players[1]
	check(op.guards.size()==4 and game.players.size()==1,"isolated patrols")
	var g=op.guards[0]
	var before=g.body.position
	await frames(20)
	check(g.body.position.distance_to(before)>0.1,"patrol movement")
	var tap=InputEventScreenTouch.new()
	tap.index=4
	tap.position=game.touch.button_positions()[3]
	tap.pressed=true
	game.touch._input(tap)
	game.yaw=atan2(p.position.x-g.body.position.x,p.position.z-g.body.position.z)
	await frames(4)
	check(game.aiming and game.camera.fov<40 and g.tag>0,"AIM tags visible patrol")
	tap.position=game.touch.button_positions()[0]
	game.touch._input(tap)
	var drag=InputEventScreenDrag.new()
	drag.index=4
	drag.relative=Vector2(12,5)
	game.touch._input(drag)
	check(game.touch.take_look()==drag.relative and game.touch.firing,"drag fire button to steer")
	tap.pressed=false
	game.touch._input(tap)
	game.touch.reset()
	p.position=Vector3(-5,0.05,22)
	g.body.position=Vector3(-5,0.05,18)
	await frames(2)
	check(not op.view_open(g.body,p),"solid crate blocks guard vision")
	p.position=Vector3(0,0.05,14)
	g.body.position=Vector3(0,0.05,9)
	g.body.rotation.y=PI
	game.yaw=0
	await frames(60)
	check(p.health<100 and op.detected,"detection and return fire")
	game.shoot(p)
	check(g.body.health==25 and game.touch.hit_time>0,"hit confirmation")
	await frames(14)
	game.shoot(p)
	check(g.body.health==0 and p.score==1,"guard defeated")
	game.damage_local(100)
	await frames(190)
	check(p.health==100 and p.previous_spawn in range(1,6),"new respawn site")
	p.position=Vector3(-14,0.05,20)
	game.yaw=0
	game.touch.move=Vector2(0,-1)
	await frames(173)
	game.touch.move=Vector2.ZERO
	check(p.position.y>2.9 and p.position.z<9,"west ramp can be climbed")
	p.position=Vector3(0,0.05,-9.6)
	await frames(35)
	check(op.progress>0 and not op.carrying,"radio interaction starts")
	p.position=Vector3(0,0.05,-6)
	await frames(3)
	check(is_zero_approx(op.progress),"leaving interrupts download")
	p.position=Vector3(0,0.05,-9.6)
	await frames(90)
	check(op.carrying,"radio download")
	p.position=Vector3(30,0.05,20)
	await frames(90)
	check(op.complete and game.debrief.visible and not game.hud.visible,"extract and debrief")
	game.start_operation()
	await frames(3)
	check(not game.operation.carrying and game.players[1].score==0 and not game.debrief.visible,"replay reset")
	game.request_exit()
	await frames(50)
	check(game.operation==null and not game.joined and game.menu.visible,"quit cleanup")
	for m in [1,2]:
		game.mode=m
		game.slots={1:0,2:1,3:2,4:3}
		game.slots.erase(2)
		check(game.next_slot()==1,"refill opposing team")
	print("FAIL operation" if failed else "PASS operation")
	quit(1 if failed else 0)
