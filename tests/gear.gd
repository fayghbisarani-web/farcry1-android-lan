extends SceneTree
const Arms=preload("res://scripts/armory.gd")
var game
var failed=false

func check(ok: bool,msg: String) -> void:
	if not ok:
		push_error(msg)
		failed=true

func _initialize() -> void:
	call_deferred("run")

func frames(n: int) -> void:
	for _i in range(n): await physics_frame

func tap(button: int) -> void:
	var event=InputEventScreenTouch.new()
	event.position=game.touch.button_positions()[button]
	event.index=5
	event.pressed=true
	game.touch._input(event)
	event.pressed=false
	game.touch._input(event)

func run() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(3)
	game.touch.touch_enabled=true
	game.start_training()
	await frames(3)
	var p=game.players[1]
	check(p.inventory==Arms.ALL,"practice loadout")
	tap(2)
	check(game.touch.message=="MAG FULL","full magazine hint")
	for i in range(4):
		check(p.weapon==i and game.gun.kind==i,"switch and viewmodel")
		game.shoot(p)
		check(p.ammo==Arms.SIZE[i]-1,"each shot consumes a round")
		check(is_equal_approx(p.cooldown,Arms.DELAY[i]),"cooldown")
		tap(3)
		await frames(2)
		check(is_equal_approx(game.camera.fov,float(Arms.ZOOM[i])) and not game.gun.visible,"zoom")
		tap(3)
		tap(4)
		await frames(20)
	check(p.weapon==Arms.KNIFE and game.gun.kind==Arms.KNIFE,"karambit in cycle")
	var prev=game.training_hits
	tap(3)
	tap(2)
	game.shoot(p)
	await frames(2)
	check(game.training_hits==prev and p.ammo==0 and p.reload_time<=0,"knife cannot fire at range or reload")
	check(game.gun.visible and not game.touch.scoped and not game.gun.muzzle.visible,"knife swing without zoom or flash")
	tap(4)
	await frames(35)
	check(p.ammo==23,"magazines survive a full cycle")
	tap(3)
	await frames(2)
	tap(2)
	await frames(28)
	check(not game.touch.scoped and not game.aiming and game.gun.visible and game.camera.fov==83,"reload exits scope")
	check(p.reload_time>0 and p.ammo==23 and game.touch.reload_fraction>0.1,"manual reload progress")
	tap(4)
	await frames(22)
	check(p.weapon==1 and p.ammo==11 and p.reload_time<=0,"changing weapon cancels reload")
	tap(2)
	await frames(62)
	check(p.ammo==12,"manual reload ends")
	p.ammo=0
	game.touch.firing=true
	await frames(2)
	game.touch.firing=false
	check(p.reload_time>0,"empty gun starts reload")
	await frames(60)
	check(p.ammo==12,"auto reload ends")
	tap(0)
	tap(1)
	await frames(2)
	check(p.ammo==11 and p.velocity.y>0,"sub-frame shot and jump taps")
	await frames(25)
	check(p.ammo==11,"released button does not keep firing")
	for map in Arms.CACHES:
		game.end_session("")
		check(game.select_map(map),"load map")
		for entry in Arms.CACHES[map]:
			await physics_frame
			var start=entry[1]+Vector3.UP*2
			var ray=PhysicsRayQueryParameters3D.create(start,entry[1]-Vector3.UP,1)
			var floor_hit=game.arena.get_world_3d().direct_space_state.intersect_ray(ray)
			check(not floor_hit.is_empty() and abs(floor_hit.position.y-entry[1].y)<0.12,"pickup on floor "+map+str(entry))
	game.start_operation()
	await frames(3)
	p=game.players[1]
	check(p.inventory==Arms.START and game.supplies.items.size()==6,"solo starts with rifle, pistol and karambit")
	for item in game.supplies.caches.slice(0,2):
		p.position=item[1]+Vector3.UP*0.05
		await frames(3)
		check(p.weapon==item[0] and p.owns(item[0]),"collect and auto-equip")
	check(p.inventory==Arms.ALL,"all five owned")
	p.restock()
	check(p.ammo==6,"respawn respects active weapon capacity")
	game.end_session("done")
	check(game.supplies==null,"supply cleanup")
	print("FAIL gear" if failed else "PASS gear")
	quit(1 if failed else 0)
