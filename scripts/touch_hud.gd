extends Control
## Multitouch: left drag moves; right drag looks; drag on FIRE to keep tracking a moving target.
var scoped:=false
var hit_time:=0.0
var damage_time:=0.0
var waypoint:=Vector2.ZERO
var objective_text:=""
var progress:=0.0
var tags: Array[Vector2]=[]
var move := Vector2.ZERO
var firing := false
var jumping := false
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
	reloading=false
	queue_redraw()

func button_positions() -> Array[Vector2]:
	return [size-Vector2(100,190),size-Vector2(185,83),size-Vector2(75,70),size-Vector2(215,210)]

func _input(event: InputEvent) -> void:
	if not touch_enabled or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var id = event.index
		var p = event.position
		if event.pressed:
			var buttons = button_positions()
			if p.distance_to(buttons[0])<50 and fire_id==-1:
				fire_id=id
				firing=true
			elif p.distance_to(buttons[1])<42 and jump_id==-1:
				jump_id=id
				jumping=true
			elif p.distance_to(buttons[2])<38 and reload_id==-1:
				reload_id=id
				reloading=true
			elif p.distance_to(buttons[3])<44:
				scoped=not scoped
			elif p.x<size.x*0.43 and move_id==-1 and p.y>size.y*0.30:
				move_id=id
				origin=p
			elif p.x>=size.x*0.43 and look_id==-1 and p.y>75:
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
				jump_id=-1
				jumping=false
			if id==reload_id:
				reload_id=-1
				reloading=false
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index==move_id:
			move=((event.position-origin)/75.0).limit_length()
		elif event.index==look_id or event.index==fire_id:
			look_delta+=event.relative
		queue_redraw()

func take_look() -> Vector2:
	var result=look_delta
	look_delta=Vector2.ZERO
	return result

func track(camera: Camera3D,op,dt: float) -> void:
	hit_time=maxf(hit_time-dt,0)
	damage_time=maxf(damage_time-dt,0)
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
	var amber=Color("#ffcc60")
	var dark=Color(0.018,0.065,0.08,0.81)
	draw_rect(Rect2(36,12,632,58),Color(0.01,0.047,0.055,0.57))
	draw_rect(Rect2(size.x-401,12,365,58),Color(0.01,0.047,0.055,0.57))
	if damage_time>0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1.0,0.18,0.1,damage_time*2),false,28)
	if scoped:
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
	if not touch_enabled: return
	var base=origin if move_id!=-1 else Vector2(135,size.y-135)
	draw_circle(base,76,Color(0,0,0,0.35))
	draw_arc(base,76,0,TAU,52,Color(1,1,1,0.48),2,true)
	draw_circle(base+move*58,29,Color(0.8,0.95,0.85,0.6))
	var labels=["FIRE","JUMP","LOAD","1x" if scoped else "AIM"]
	var radii=[50.0,42.0,38.0,44.0]
	var active=[firing,jumping,reloading,scoped]
	var buttons=button_positions()
	for i in range(buttons.size()):
		var ink=amber if i==0 or active[i] else Color.WHITE
		draw_circle(buttons[i],radii[i],amber if active[i] else dark)
		draw_arc(buttons[i],radii[i],0,TAU,56,ink,2.5,true)
		caption(buttons[i],labels[i],18,dark if active[i] else ink)
