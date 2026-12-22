extends SceneTree
var game
var failed=false

func check(ok: bool,reason: String):
	if not ok:
		push_error(reason)
		failed=true

func _initialize(): call_deferred("run")
func frames(n:=2):
	for i in range(n): await physics_frame

func jump_button(down: bool):
	var press=InputEventScreenTouch.new()
	press.index=4
	press.pressed=down
	press.position=game.touch.button_positions()[1]
	game.touch._input(press)

func run():
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	await frames()
	game.touch.touch_enabled=true
	var config="user://vf-field-check.cfg"
	game.menu.profile_path=config
	game.menu.show_page("character")
	game.menu.handle.text="لایق 8888"
	game.menu.choose(3)
	game.menu.pick("hat",1)
	game.menu.pick("cloth",2)
	game.menu.pick("tint",4)
	game.menu.save_choice()
	check(game.Profiles.read_details(3,config)==["لایق 8888",game.Profiles.pack(2,1,4)],"outfit persistence")
	DirAccess.remove_absolute(config)
	for map in game.Catalog.IDS:
		game.start_training(map)
		var me=game.players[1]
		await frames(5)
		var world=game.arena.get_world_3d().direct_space_state
		var shape=PhysicsShapeQueryParameters3D.new()
		shape.shape=me.capsule.shape
		shape.collision_mask=1
		var points=game.Spawns.SITES[map].duplicate()
		check(points.size()==6,"six sites")
		for i in range(8): points.append(game.arena.spawn_point(i))
		for pickup in game.Arms.CACHES[map]: points.append(pickup[1]+Vector3.UP*0.06)
		for point in points:
			shape.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*0.9)
			check(world.intersect_shape(shape).is_empty(),"blocked "+map+str(point))
		for tower in game.arena.towers:
			me.position=tower+Vector3(0,0.06,13.2)
			game.yaw=0
			me.velocity=Vector3.ZERO
			game.touch.move=Vector2(0,-1)
			await frames(207)
			game.touch.move=Vector2.ZERO
			await frames(4)
			print("Tower ",tower," reached ",me.position)
			check(me.position.y>5.95 and absf(me.position.z-tower.z)<1.55,"stair ascent "+map)
			me.equip(game.Arms.SNIPER)
			game.touch.scoped=true
			jump_button(true)
			await frames(36)
			jump_button(false)
			await frames(3)
			check(me.crouched and game.camera.position.y-me.position.y<1.1 and me.capsule.shape.height<1.3,"low scoped camera")
			var peek=game.camera.position
			check(world.intersect_ray(PhysicsRayQueryParameters3D.create(peek,peek+Vector3.FORWARD*2.35,1)).is_empty(),"sight over firing rest")
			# From the central deck a crouching player must also be able to shoot down.
			var center=tower+Vector3.UP*(6.0+me.eye_height)
			for dir in [Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
				check(world.intersect_ray(PhysicsRayQueryParameters3D.create(center,center+dir*2.35-Vector3.UP*0.48,1)).is_empty(),"down-angle sight "+map)
			jump_button(true)
			await frames(26)
			jump_button(false)
			await frames(16)
			check(not me.crouched and me.eye_height>1.55,"stand again")
			game.touch.scoped=false
			game.touch.move=Vector2(0,1)
			await frames(212)
			game.touch.move=Vector2.ZERO
			await frames(9)
			check(me.position.y<0.24 and me.position.z-tower.z>12.0,"descend safely "+map)
		# A press and a release arrive together before the next host step.
		var rounds=me.ammo
		game.apply_input(1,Vector2.ZERO,0,0,true,true)
		game.apply_input(1,Vector2.ZERO,0,0,false,false)
		await frames(4)
		check(me.ammo==rounds-1 and me.position.y>0.1,"coalesced taps")
		var seen={}
		for j in range(75):
			var prior=me.previous_spawn
			me.position=game.Spawns.pick(game,me)
			check(prior!=me.previous_spawn,"never respawn twice at same site")
			seen[me.previous_spawn]=true
		check(seen.size()==6,"all sites eligible "+map)
		game.end_session("")
	game.start_operation()
	await frames(6)
	var g=game.operation.guards[0].body
	game.operation.hurt(g,100)
	check(g.avatar.visible and not g.collision_layer,"guard down")
	game.damage_local(100)
	await frames(33)
	check(game.camera.position.y-game.players[1].position.y<0.25 and absf(game.camera.rotation.z)>1,"camera fell")
	check(g.avatar.visible and g.avatar.rotation.x>1.4,"grounded body")
	await frames(52)
	check(g.avatar.visible and not g.fall_mat,"body remains for one second")
	await frames(14)
	check(g.avatar.visible and g.fall_mat!=null,"fade")
	await frames(22)
	check(not g.avatar.visible,"body gone")
	await frames(72)
	check(not game.touch.dead and game.camera.position.y-game.players[1].position.y>1.5,"reset death view")
	game.end_session("")
	print("FAIL field" if failed else "PASS field")
	quit(1 if failed else 0)
