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
		guards.append({"body":body,"route":route,"dest":1,"alert":0.0,"delay":0.0,"tag":0.0,"burst":0,"side":1.0 if i%2==0 else -1.0,
			"footwork":0.68+0.13*i,"memory":0.0,"last":route[0],"pause":0.0})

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
		var wanted=Vector3.ZERO
		var flat=Vector3(offset.x,0,offset.z).normalized()
		var face=flat
		g.memory=maxf(0,g.memory-dt)
		if spotted:
			g.last=player.position
			g.memory=1.85
			# Advance or back away, with staggered lateral steps during a burst.
			g.footwork-=dt
			if g.footwork<=0.0 or b.is_on_wall():
				g.side=-g.side
				g.footwork=1.38+0.55*sin(abs(b.peer_id)*1.7+elapsed*1.8)
			var forward=clampf((dist-9.7)*0.175,-1.0,1.4)
			var lateral=g.side*(0.86+0.27*sin(elapsed*3.5+b.peer_id))
			wanted=flat*forward+flat.cross(Vector3.UP)*lateral
			if g.alert<0.95: wanted*=0.44
			if g.burst>0: wanted*=0.61
			b.pitch=lerp_angle(b.pitch,atan2(offset.y+player.eye_height-1.52,maxf(0.01,dist)),minf(1.0,dt*9))
			if g.alert>=1.0 and g.delay<=0.0 and dir.dot(-b.global_basis.z)>0.84:
				detected=true
				b.play_attack()
				game.sfx.distant(b.position+Vector3.UP*1.34,0)
				if g.burst==0:
					g.burst=1
					g.delay=0.165
					game.damage_local(5,b.position)
				else:
					g.burst=0
					g.delay=1.15+0.12*abs(b.peer_id)
					game.damage_local(4,b.position)
		else:
			g.burst=0
			b.pitch=move_toward(b.pitch,0.0,dt*2.0)
			var way: Vector3=(g.last if g.memory>0 else g.route[g.dest])-b.position
			way.y=0
			g.pause=maxf(0,g.pause-dt)
			if way.length()<0.36:
				if g.memory>0: g.memory=0
				else:
					g.dest=1-g.dest
					g.pause=0.45+0.16*abs(b.peer_id)
			face=way.normalized()
			if g.pause<=0:
				wanted=face*(2.12 if g.memory>0 else 1.61)
				if b.is_on_wall(): wanted+=face.cross(Vector3.UP)*g.side*1.68
		if face.length_squared()>0.01:
			b.rotation.y=lerp_angle(b.rotation.y,atan2(-face.x,-face.z),1.0-exp(-dt*(10.0 if spotted else 5.4)))
		var velocity=Vector3(b.velocity.x,0,b.velocity.z).move_toward(wanted,7.0*dt)
		velocity.y=maxf(-12.0,b.velocity.y-16*dt)
		b.velocity=velocity
		b.move_and_slide()
		b.animate_stride(dt)
		if g.alert>0.1: alert_count+=1
	cover_time=0.0 if exposed else cover_time+dt
	if cover_time>4 and player.health>0 and player.health<100:
		player.health=mini(100,player.health+5)
		cover_time=3.72
