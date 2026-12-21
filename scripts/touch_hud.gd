extends Control
## Multitouch: left drag moves; right drag looks; drag on FIRE to keep tracking a moving target.
const A=preload("res://scripts/armory.gd")
signal cycle_pressed
signal reload_pressed
var scoped:=false
var underwater:=false
var weapon:=0
var bullets:=24
var inventory:=A.START
var reload_fraction:=-1.0
var message:=""
var message_time:=0.0
var swap_flash:=0.0
var hit_time:=0.0
var damage_time:=0.0
var incoming:=0.0
var edge:=Vector2.UP
const WARNING=0.69
var waypoint:=Vector2.ZERO
var objective_text:=""
var progress:=0.0
var tags: Array[Vector2]=[]
var move := Vector2.ZERO
var firing := false
var jumping := false
var fire_tap := false
var jump_tap := false
var crouched:=false
var jump_duration:=0.0
var hold_done:=false
var dead:=false
var reloading := false
var look_delta := Vector2.ZERO
var move_id := -1
var look_id := -1
var fire_id := -1
var jump_id := -1
var reload_id := -1
var origin := Vector2.ZERO
var touch_enabled := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset()
	elif what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		reset()

func reset() -> void:
	scoped=false
	underwater=false
	message_time=0
	swap_flash=0
	reload_fraction=-1
	hit_time=0
	damage_time=0
	objective_text=""
	tags.clear()
	move_id=-1
	look_id=-1
	fire_id=-1
	jump_id=-1
	reload_id=-1
	move=Vector2.ZERO
	look_delta=Vector2.ZERO
	firing=false
	jumping=false
	fire_tap=false
	jump_tap=false
	crouched=false
	jump_duration=0.0
	hold_done=false
	dead=false
	reloading=false
	queue_redraw()

func button_positions() -> Array[Vector2]:
	return [size-Vector2(108,192),size-Vector2(209,80),size-Vector2(94,71),size-Vector2(233,211),size-Vector2(326,91)]

func _input(event: InputEvent) -> void:
	if not touch_enabled or dead or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var id = event.index
		var p = event.position
		if event.pressed:
			var buttons = button_positions()
			if p.distance_to(buttons[0])<55 and fire_id==-1:
				fire_id=id
				firing=true
				fire_tap=true
			elif p.distance_to(buttons[1])<45 and jump_id==-1:
				jump_id=id
				jumping=true
				jump_duration=0
				hold_done=false
			elif p.distance_to(buttons[2])<42 and reload_id==-1 and weapon!=A.KNIFE:
				reload_id=id
				reloading=true
				reload_pressed.emit()
			elif p.distance_to(buttons[3])<44 and weapon!=A.KNIFE:
				scoped=not scoped
			elif p.distance_to(buttons[4])<46:
				swap_flash=0.18
				cycle_pressed.emit()
			elif p.x<size.x*0.28 and move_id==-1 and p.y>size.y*0.54:
				move_id=id
				origin=p
			elif look_id==-1 and p.y>75:
				look_id=id
		else:
			if id==move_id:
				move_id=-1
				move=Vector2.ZERO
			if id==look_id: look_id=-1
			if id==fire_id:
				fire_id=-1
				firing=false
			if id==jump_id:
				if not hold_done:
					jump_tap=true
					crouched=false
				jump_id=-1
				jumping=false
			if id==reload_id:
				reload_id=-1
				reloading=false
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index==move_id:
			move=((event.position-origin)/60.0).limit_length()
		elif event.index==look_id or event.index==fire_id:
			look_delta+=event.relative
		queue_redraw()

func take_look() -> Vector2:
	var result=look_delta
	look_delta=Vector2.ZERO
	return result

func take_fire() -> bool:
	var result=firing or fire_tap
	fire_tap=false
	return result

func take_jump() -> bool:
	if jump_id!=-1 and not hold_done:
		jump_duration+=get_physics_process_delta_time()
		if jump_duration>=0.32:
			hold_done=true
			crouched=not crouched
			notify_player("CROUCH" if crouched else "STAND")
	var result=(jumping and jump_id==-1) or jump_tap
	jump_tap=false
	return result

func notify_player(msg: String) -> void:
	message=msg
	message_time=1.45

func warn(angle: float) -> void:
	incoming=angle
	damage_time=WARNING

func direction_edge(view_yaw: float) -> Vector2:
	# Incoming angle is a world bearing. Keep the cue aligned when turning.
	var delta=incoming-view_yaw
	var v=Vector2(sin(delta),cos(delta))
	if absf(v.x)>absf(v.y): return Vector2.RIGHT if v.x>0 else Vector2.LEFT
	return Vector2.DOWN if v.y>0 else Vector2.UP

func draw_warning() -> void:
	if damage_time<=0: return
	var k=minf(1.0,damage_time/WARNING*1.68)
	var middle=(Vector2.ONE+edge)*size*0.5
	var tangent=edge.orthogonal()
	var half_length=(size.x if edge.y!=0 else size.y)*0.355
	var inner=Color(0.87,0.02,0.014,0.0)
	for i in range(24):
		var a=-1.0+i/12.0
		var b=a+1.0/12.0
		var start=middle+tangent*(half_length*a)
		var end=middle+tangent*(half_length*b)
		var wa=maxf(0.0,1.0-a*a)
		var wb=maxf(0.0,1.0-b*b)
		var depth=size.y*0.14
		draw_polygon(PackedVector2Array([start,end,end-edge*maxf(wb*depth,0.4),start-edge*maxf(wa*depth,0.4)]),PackedColorArray([Color(1,0.025,0.015,k*wa),Color(1,0.025,0.015,k*wb),inner,inner]))
	var tip=middle-edge*25
	draw_polyline(PackedVector2Array([tip-tangent*30-edge*14,tip,tip+tangent*30-edge*14]),Color(1,0.3,0.21,k),5.0,true)

func track(camera: Camera3D,op,dt: float,player) -> void:
	weapon=player.weapon
	inventory=player.inventory
	bullets=player.ammo
	reload_fraction=1.0-player.reload_time/A.RELOAD[weapon] if player.reload_time>0 else -1.0
	message_time=maxf(0,message_time-dt)
	swap_flash=maxf(0,swap_flash-dt)
	hit_time=maxf(hit_time-dt,0)
	damage_time=maxf(damage_time-dt,0)
	if damage_time>0: edge=direction_edge(camera.rotation.y)
	tags.clear()
	objective_text=""
	if op!=null and not op.complete:
		var target=op.objective()+Vector3.UP*2.7
		var distance=camera.position.distance_to(target)
		progress=op.progress/1.4
		objective_text=("EXTRACT" if op.carrying else "RADIO")+"  %d m" % roundi(distance)
		var offset=camera.to_local(target)
		if offset.z>=-0.1:
			waypoint=Vector2(86 if offset.x<0 else size.x-86, size.y*0.42)
		else:
			waypoint=camera.unproject_position(target).clamp(Vector2(86,147),size-Vector2(86,154))
		if waypoint.distance_to(size/2)<74: waypoint.y=size.y*0.5-88
		for g in op.guards:
			if g.body.health<=0 or g.tag<=0: continue
			var point: Vector3=g.body.position+Vector3.UP*2.06
			if camera.is_position_in_frustum(point):
				tags.append(camera.unproject_position(point))
	queue_redraw()

func caption(p: Vector2,txt: String,sz: int,tint: Color) -> void:
	var font=ThemeDB.fallback_font
	var w=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(font,p+Vector2(-w/2,sz*0.34),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,tint)

func _draw() -> void:
	var center=size/2
	if underwater:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.005,0.085,0.135,0.94))
		caption(center,"DROWNED",38,Color("#8cd9e9"))
		caption(center+Vector2(0,53),"Respawning…",22,Color.WHITE)
		return
	if dead:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.025,0.02,0.23))
		draw_warning()
		caption(Vector2(center.x,size.y*0.73),"RESPAWNING…",26,Color("#fff5db"))
		return
	var amber=Color("#ffcc60")
	var dark=Color(0.018,0.065,0.08,0.81)
	draw_rect(Rect2(36,12,536,58),Color(0.01,0.047,0.055,0.57))
	draw_rect(Rect2(size.x-401,12,365,58),Color(0.01,0.047,0.055,0.57))
	draw_warning()
	if scoped and reload_fraction<0:
		if weapon==A.SNIPER:
			draw_arc(center,215,0,TAU,112,Color(0,0.04,0.05,0.85),9,true)
			for i in range(4):
				var v=Vector2.RIGHT.rotated(i*PI*0.5)
				draw_line(center+v*20,center+v*211,dark,1.8,true)
				draw_line(center+v*138,center+v*211,dark,6,true)
		draw_arc(center,125,0,TAU,90,Color(0.05,0.1,0.1,0.52),2,true)
		for s in [-1,1]:
			draw_line(center+Vector2(46*s,0),center+Vector2(125*s,0),dark,2)
			for i in [68,91,114]:
				draw_line(center+Vector2(i*s,-4),center+Vector2(i*s,4),dark,2)
	for i in range(4):
		var dir=Vector2.RIGHT.rotated(i*PI*0.5)
		draw_line(center+dir*4,center+dir*15,dark,5,true)
		draw_line(center+dir*5,center+dir*14,Color.WHITE,2.4,true)
		if hit_time>0:
			var diag=dir.rotated(PI/4)
			draw_line(center+diag*10,center+diag*20,amber,3,true)
	draw_circle(center,1.9,amber)
	for p in tags:
		draw_colored_polygon(PackedVector2Array([p+Vector2(-8,-10),p+Vector2(8,-10),p]),Color("#ff6b4c"))
	if not objective_text.is_empty():
		var p=waypoint
		draw_rect(Rect2(p-Vector2(72,41),Vector2(144,26)),dark)
		caption(p+Vector2(0,-29),objective_text,16,amber)
		draw_polyline(PackedVector2Array([p+Vector2.UP*10,p+Vector2.RIGHT*10,p+Vector2.DOWN*10,p+Vector2.LEFT*10,p+Vector2.UP*10]),amber,3,true)
		if progress>0:
			draw_arc(center,37,-PI/2,-PI/2+progress*TAU,48,amber,6,true)
	draw_ammo(dark,amber)
	if not touch_enabled: return
	var base=origin if move_id!=-1 else Vector2(122,size.y-122)
	draw_circle(base,60,Color(0,0,0,0.35))
	draw_arc(base,60,0,TAU,52,Color(1,1,1,0.48),2,true)
	draw_circle(base+move*45,24,Color(0.8,0.95,0.85,0.6))
	var radii=[55.0,45.0,42.0,44.0,46.0]
	var active=[firing,jumping or crouched,reloading or reload_fraction>=0,scoped,swap_flash>0]
	var buttons=button_positions()
	for i in range(buttons.size()):
		if weapon==A.KNIFE and i in [2,3]: continue
		var p=buttons[i]
		var ink=amber if i==0 or active[i] else Color.WHITE
		draw_circle(p,radii[i]+2,Color(0,0,0,0.22))
		draw_circle(p,radii[i],amber if active[i] else dark)
		draw_arc(p,radii[i],0,TAU,64,ink,2.4,true)
		icon(i,p,dark if active[i] else ink)
		if i==1 and jump_id!=-1 and not hold_done:
			draw_arc(p,50,-PI/2,-PI/2+TAU*jump_duration/0.32,32,amber,5,true)
		if i==2 and reload_fraction>=0:
			draw_arc(p,48,-PI/2,-PI/2+TAU*reload_fraction,48,amber,5,true)

func draw_ammo(dark: Color,amber: Color) -> void:
	var p=Vector2(size.x/2,size.y-55)
	var accent=A.COLOR[weapon]
	draw_rect(Rect2(p-Vector2(128,31),Vector2(256,62)),dark)
	draw_rect(Rect2(p-Vector2(128,31),Vector2(4,62)),accent)
	caption(p+Vector2(-61,-6),A.NAMES[weapon],18,accent)
	if weapon==A.KNIFE: caption(p+Vector2(51,-4),"MELEE",18,Color.WHITE)
	else: caption(p+Vector2(51,-4),"%02d / %02d" % [bullets,A.SIZE[weapon]],23,Color.WHITE if bullets>2 else amber)
	for i in range(A.NAMES.size()):
		var color=accent if i==weapon else (Color.WHITE if (inventory & (1<<i)) else Color("#526267"))
		draw_rect(Rect2(p+Vector2(-110+20*i,13),Vector2(15,4)),color)
	var value=reload_fraction if reload_fraction>=0 else (1.0 if weapon==A.KNIFE else float(bullets)/A.SIZE[weapon])
	draw_rect(Rect2(p+Vector2(-1,13),Vector2(106,4)),Color("#586367"))
	draw_rect(Rect2(p+Vector2(-1,13),Vector2(106*value,4)),amber if reload_fraction>=0 else accent)
	if reload_fraction>=0 or message_time>0:
		draw_rect(Rect2(p-Vector2(128,66),Vector2(256,31)),dark)
		caption(p-Vector2(0,51),"RELOADING   %d%%" % int(reload_fraction*100) if reload_fraction>=0 else message,17,amber)

func stroke(p: Vector2,points: Array,c: Color,w:=3.6) -> void:
	var line=PackedVector2Array()
	for q in points: line.append(p+q)
	draw_polyline(line,c,w,true)

func icon(id: int,p: Vector2,c: Color) -> void:
	match id:
		0: # projectile with motion streaks
			if weapon==A.KNIFE:
				draw_arc(p+Vector2(18,15),7,0,TAU,24,c,4,true)
				stroke(p,[Vector2(14,11),Vector2(1,-3)],c,9)
				stroke(p,[Vector2(-9,3),Vector2(7,-13)],c,4)
				draw_colored_polygon(PackedVector2Array([p+Vector2(-5,0),p+Vector2(-17,-6),p+Vector2(-23,-18),p+Vector2(-23,-29),p+Vector2(-16,-18),p+Vector2(3,-10)]),c)
				return
			var axis=Vector2(0.707,-0.707)
			var n=axis.orthogonal()
			var shape=PackedVector2Array()
			for q in [Vector2(-11,9),Vector2(11,9),Vector2(20,6),Vector2(28,0),Vector2(20,-6),Vector2(11,-9),Vector2(-11,-9)]:
				shape.append(p+axis*q.x+n*q.y)
			draw_colored_polygon(shape,c)
			draw_line(p-axis*15-n*10,p-axis*15+n*10,c,4,true)
			for s in [-1,0,1]:
				draw_line(p-axis*21+n*s*7,p-axis*(35-abs(s)*8)+n*s*7,c,3,true)
		1: # leaping silhouette
			if crouched:
				draw_circle(p+Vector2(7,-14),6,c)
				stroke(p,[Vector2(3,-7),Vector2(-10,6),Vector2(8,5),Vector2(11,18),Vector2(19,18)],c,5.8)
				stroke(p,[Vector2(1,-5),Vector2(9,0),Vector2(20,-3)],c,4.2)
				stroke(p,[Vector2(-10,6),Vector2(-1,17),Vector2(-19,17)],c,5.6)
				return
			draw_circle(p+Vector2(4,-17),5.6,c)
			stroke(p,[Vector2(-19,-6),Vector2(-8,-3),Vector2(2,-8),Vector2(13,-11),Vector2(19,-22)],c,4.4)
			draw_line(p+Vector2(2,-8),p+Vector2(-4,7),c,7,true)
			stroke(p,[Vector2(-22,8),Vector2(-13,15),Vector2(-4,7),Vector2(10,4),Vector2(13,18)],c,5.2)
			draw_line(p+Vector2(-14,24),p+Vector2(15,24),c,2,true)
		2: # magazine and a curved reload arrow
			draw_arc(p,20,-1.36,3.98,44,c,3.8,true)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-8,-19),p+Vector2(-21,-16),p+Vector2(-10,-6)]),c)
			stroke(p,[Vector2(-5,-10),Vector2(7,-8),Vector2(3,12),Vector2(-9,9),Vector2(-5,-10)],c,3)
			for j in range(3): draw_line(p+Vector2(-3-j,-5+5*j),p+Vector2(4-j,-4+5*j),c,2,true)
		3: # optical sight
			draw_arc(p,17,0,TAU,48,c,3.6,true)
			draw_circle(p,3.3,c)
			for i in range(4):
				var d=Vector2.RIGHT.rotated(i*PI/2)
				draw_line(p+d*10,p+d*25,c,3.6,true)
		4: # cycle through the backpack
			for s in [-1,1]:
				draw_line(p+Vector2(-20,-8)*s,p+Vector2(19,-8)*s,c,4.2,true)
				stroke(p,[Vector2(10,-17)*s,Vector2(20,-8)*s,Vector2(10,1)*s],c,4.2)
