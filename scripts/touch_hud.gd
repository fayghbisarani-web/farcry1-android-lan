extends Control
## Multitouch: left drag moves; right drag looks; three action zones.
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
	return [size-Vector2(100,190),size-Vector2(185,83),size-Vector2(75,70)]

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
		elif event.index==look_id:
			look_delta+=event.relative
		queue_redraw()

func take_look() -> Vector2:
	var result=look_delta
	look_delta=Vector2.ZERO
	return result

func _draw() -> void:
	var center=size/2
	draw_line(center-Vector2(12,0),center-Vector2(4,0),Color.WHITE,2)
	draw_line(center+Vector2(4,0),center+Vector2(12,0),Color.WHITE,2)
	draw_line(center-Vector2(0,12),center-Vector2(0,4),Color.WHITE,2)
	draw_line(center+Vector2(0,4),center+Vector2(0,12),Color.WHITE,2)
	if not touch_enabled:
		return
	var base=origin if move_id!=-1 else Vector2(125,size.y-135)
	draw_circle(base,76,Color(0,0,0,0.35))
	draw_arc(base,76,0,TAU,48,Color(1,1,1,0.4),2)
	draw_circle(base+move*58,28,Color(0.8,0.95,0.85,0.4))
	var labels=["FIRE","JUMP","LOAD"]
	var radii=[45.0,39.0,35.0]
	var active=[firing,jumping,reloading]
	var font=ThemeDB.fallback_font
	var buttons=button_positions()
	for i in range(3):
		draw_circle(buttons[i],radii[i],Color(0.45,0.65,0.48,0.7) if active[i] else Color(0.08,0.13,0.12,0.65))
		draw_arc(buttons[i],radii[i],0,TAU,40,Color(1,1,1,0.6),2)
		var width=font.get_string_size(labels[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		draw_string(font,buttons[i]+Vector2(-width/2,6),labels[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
