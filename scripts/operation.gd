extends RefCounted
## Single-player objective. Guards never enter the multiplayer roster.
const Island=preload("res://scripts/relay.gd")
const Fighter=preload("res://scripts/fighter.gd")
var guards=[]
var progress:=0.0
var carrying:=false
var complete:=false
var detected:=false
var elapsed:=0.0
var alert_count:=0
var cover_time:=0.0
var extracted_time:=0.0

func start(arena) -> void:
	for i in range(Island.PATROLS.size()):
		var body=Fighter.new()
		arena.add_child(body)
		body.setup(-1-i,3,false,true,preload("res://scripts/identities.gd").GUARD)
		var route=Island.PATROLS[i]
		body.position=route[0]+Vector3.UP*0.05
		body.health=50
		body.look_at(route[1]+Vector3.UP*0.05)
		guards.append({"body":body,"route":route,"dest":1,"alert":0.0,"delay":0.0,"tag":0.0})

func clear() -> void:
	for g in guards:
		g.body.collision_layer=0
		g.body.queue_free()
	guards.clear()

func objective() -> Vector3:
	return Island.EXIT if carrying else Island.RADIO

func hurt(target,damage: int) -> bool:
	for g in guards:
		if g.body==target and target.health>0:
			target.health=maxi(0,target.health-damage)
			g.alert=1.0
			g.tag=3.0
			if target.health==0:
				target.down()
			return true
	return false

func view_open(body,player) -> bool:
	var start=body.position+Vector3.UP*1.52
	var end=player.position+Vector3.UP*(player.eye_height-0.31)
	var query=PhysicsRayQueryParameters3D.create(start,end,1)
	return body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func update(game,player,dt: float) -> void:
	if complete: return
	elapsed+=dt
	var distance=player.position.distance_to(objective())
	if distance<2.8 and player.health>0:
		progress+=dt
		if progress>=1.4:
			progress=0.0
			if carrying:
				complete=true
				extracted_time=elapsed
				game.finish_operation()
				return
			carrying=true
			game.sfx.play_cue("sync")
	else:
		progress=0.0
	alert_count=0
	var exposed=false
	for g in guards:
		var b=g.body
		if b.health<=0:
			b.collapse(dt,true)
			continue
		var offset: Vector3=player.position-b.position
		var dist=offset.length()
		var dir=offset.normalized()
		var clear_los=player.health>0 and dist<62 and view_open(b,player)
		g.tag=maxf(g.tag-dt,0)
		if clear_los and game.aiming:
			var to_guard: Vector3=(b.position+Vector3.UP*1.3-game.camera.position).normalized()
			if to_guard.dot(-game.camera.global_basis.z)>0.996:
				g.tag=8.0
		var noise=game.flash>0 and dist<32
		var facing=dir.dot(-b.global_basis.z)>0.32
		var spotted=clear_los and (noise or dist<5.0 or (dist<21 and (facing or g.alert>0.1)))
		if spotted:
			g.alert=minf(1.0,g.alert+dt*(3.0 if noise or dist<6 else 1.25))
			exposed=true
		else:
			g.alert=maxf(0.0,g.alert-dt*0.5)
		g.delay=maxf(0,g.delay-dt)
		if spotted:
			b.rotation.y=atan2(-offset.x,-offset.z)
			b.velocity=Vector3.ZERO
			if g.alert>=1.0 and g.delay<=0.0:
				g.delay=1.35+0.12*abs(b.peer_id)
				detected=true
				game.damage_local(9)
		else:
			var way: Vector3=g.route[g.dest]-b.position
			way.y=0
			if way.length()<0.3:
				g.dest=1-g.dest
			else:
				b.rotation.y=atan2(-way.x,-way.z)
				b.velocity=way.normalized()*1.65
				b.move_and_slide()
		b.animate_stride(dt)
		if g.alert>0.1: alert_count+=1
	cover_time=0.0 if exposed else cover_time+dt
	if cover_time>4 and player.health>0 and player.health<100:
		player.health=mini(100,player.health+5)
		cover_time=3.72
