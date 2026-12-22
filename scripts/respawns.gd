extends RefCounted
## Six protected ground-level choices. Keep the eight initial team slots separate.
const SITES={
	"relay_cay":[Vector3(0,0.06,32),Vector3(0,0.06,-32),Vector3(-32,0.06,0),Vector3(32,0.06,0),Vector3(-25,0.06,26),Vector3(25,0.06,-26)],
	"green_refuge":[Vector3(-18,0.06,-18),Vector3(18,0.06,18),Vector3(-18,0.06,18),Vector3(18,0.06,-18),Vector3(-28,0.06,0),Vector3(28,0.06,0)],
	"tidal_watch":[Vector3(-19,0.06,-17),Vector3(19,0.06,17),Vector3(-19,0.06,17),Vector3(19,0.06,-17),Vector3(0,0.06,-31),Vector3(0,0.06,31)]}

static func pick(game,p) -> Vector3:
	var choices=SITES[game.arena.map_id]
	var threats=[]
	for other in game.players.values():
		if other!=p and other.health>0: threats.append(other)
	if game.operation!=null:
		for guard in game.operation.guards:
			if guard.body.health>0: threats.append(guard.body)
	var pool=[]
	var fallback=0
	var best=-INF
	var world=game.arena.get_world_3d().direct_space_state
	for index in range(6):
		if index==p.previous_spawn: continue
		var point: Vector3=choices[index]
		var distance=point.distance_to(p.position)
		var nearest=100.0
		var seen=0
		for other in threats:
			var d=point.distance_to(other.position)
			nearest=minf(d,nearest)
			if d<27.0 and (other.peer_id<0 or game.mode==0 or other.team!=p.team):
				var ray=PhysicsRayQueryParameters3D.create(point+Vector3.UP*1.35,other.position+Vector3.UP*1.35,1)
				if world.intersect_ray(ray).is_empty(): seen+=1
		var score=minf(nearest,40.0)-seen*14.0+minf(distance,15.0)*0.4+randf()*3.0
		if nearest<3.0: score-=100
		if score>best:
			fallback=index
			best=score
		if distance>=6 and nearest>=10.0 and seen==0: pool.append(index)
	p.previous_spawn=fallback if pool.is_empty() else pool.pick_random()
	return choices[p.previous_spawn]
