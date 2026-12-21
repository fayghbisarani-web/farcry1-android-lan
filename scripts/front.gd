extends Control
## Artwork and hit targets share the same 1536 by 864 reference frame.
const ART=preload("res://interface/frontier.webp")
const FONT=preload("res://interface/NotoSansArabic-Bold.ttf")
const P=preload("res://scripts/identities.gd")
const MAPS=preload("res://scripts/catalog.gd")
const V=preload("res://scripts/visuals.gd")
const MODEL=preload("res://scripts/equipment.gd")
const DESIGN=Vector2(1536,864)
const AMBER=Color("#ffcb27")
const WHITE=Color("#fff7e5")
const INK=Color("#101619")
var game
var panel=Control.new()
var shortcuts=Control.new()
var deck=Control.new()
var content=Control.new()
var page="home"
var selected:=0
var map_index:=0
var mode_index:=0
var buttons={}
var address=LineEdit.new()
var status=Label.new()
var preview: SubViewportContainer
var model: Node3D
var badge: Control
var busy:=false
var turn:=0.0
var saved_ip:=""
var profile_path=P.FILE

func at(parent: Control,n: Control,x: float,y: float,w: float,h: float) -> void:
	parent.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE

func plate(parent: Control,rect: Rect2,c: Color) -> ColorRect:
	var r=ColorRect.new()
	r.color=c
	at(parent,r,rect.position.x,rect.position.y,rect.size.x,rect.size.y)
	return r

func style(bg: Color,border: Color,thick:=2) -> StyleBoxFlat:
	var s=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(thick)
	s.corner_radius_top_left=20
	s.corner_radius_bottom_right=20
	s.corner_detail=1
	return s

func lettering(n: Control,f: int,latin:=false) -> void:
	if not latin:
		n.add_theme_font_override("font",FONT)
		n.text_direction=Control.TEXT_DIRECTION_RTL
	n.add_theme_font_size_override("font_size",f)

func text_line(parent: Control,txt: String,x: int,y: int,w: int,h: int,f: int,c:=WHITE,latin:=false) -> Label:
	var n=Label.new()
	lettering(n,f,latin)
	n.text=txt
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	n.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	n.add_theme_color_override("font_color",c)
	at(parent,n,x,y,w,h)
	return n

func key(parent: Control,id: String,txt: String,x: int,y: int,w: int,h: int,action: Callable,primary:=false,latin:=false,f:=28) -> Button:
	var n=Button.new()
	n.name=id
	n.text=txt
	lettering(n,f,latin)
	n.focus_mode=Control.FOCUS_NONE
	n.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","disabled","focus"]:
		var bg=AMBER if primary else Color("#202526")
		var edge=Color("#ffe9a4") if primary else Color("#89744e")
		if state=="pressed": bg=Color("#c79520") if primary else Color("#725016")
		if state=="hover": edge=AMBER
		if txt=="":
			bg=Color(1,0.8,0.28,0.28 if state=="pressed" else 0.0)
			edge=Color.TRANSPARENT
		n.add_theme_stylebox_override(state,style(bg,edge))
	for k in ["font_color","font_pressed_color","font_hover_color","font_focus_color"]:
		n.add_theme_color_override(k,INK if primary else WHITE)
	at(parent,n,x,y,w,h)
	n.mouse_filter=Control.MOUSE_FILTER_STOP
	n.pressed.connect(func():
		if busy and id!="back": return
		game.sfx.play_cue("swap")
		action.call())
	buttons[id]=n
	return n

func mount(owner_game) -> void:
	game=owner_game
	layout_direction=Control.LAYOUT_DIRECTION_LTR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fill=TextureRect.new()
	fill.texture=ART
	fill.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	fill.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fill.modulate=Color("#37332c")
	add_child(fill)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.name="MainMenuPanel"
	panel.layout_direction=Control.LAYOUT_DIRECTION_LTR
	at(self,panel,0,0,1536,864)
	var image=TextureRect.new()
	image.texture=ART
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	at(panel,image,0,0,1536,864)
	at(panel,shortcuts,0,0,1536,864)
	key(shortcuts,"character","",1067,508,442,92,show_page.bind("character"))
	key(shortcuts,"multi","",1067,606,442,93,show_page.bind("multi"))
	key(shortcuts,"play","",1067,708,442,114,show_page.bind("play"))
	key(shortcuts,"profile","",30,710,396,120,show_page.bind("character"))
	badge=Control.new()
	at(panel,badge,0,0,430,850)
	update_badge()
	at(panel,deck,0,0,1536,864)
	plate(deck,Rect2(0,0,1536,864),Color(0.03,0.045,0.05,0.33))
	plate(deck,Rect2(874,0,662,864),Color(0.035,0.05,0.055,0.985))
	plate(deck,Rect2(874,0,3,864),Color("#88682a"))
	plate(deck,Rect2(873,55,6,94),AMBER)
	at(deck,content,0,0,1536,864)
	key(deck,"back","بازگشت",924,54,151,72,go_back,false,false,24)
	lettering(address,31,true)
	address.placeholder_text="192.168.x.x"
	address.alignment=HORIZONTAL_ALIGNMENT_CENTER
	address.text_direction=Control.TEXT_DIRECTION_LTR
	address.max_length=21
	address.add_theme_stylebox_override("normal",style(Color("#121819"),Color("#826c44")))
	address.add_theme_stylebox_override("focus",style(Color("#151c1c"),AMBER))
	at(deck,address,925,358,557,80)
	address.mouse_filter=Control.MOUSE_FILTER_STOP
	address.text_submitted.connect(func(_value): connect_manual())
	lettering(status,21)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color",AMBER)
	at(deck,status,925,730,557,106)
	show_page("home")
	fit()

func fit() -> void:
	var view=get_viewport().get_visible_rect().size
	if view.x<1 or view.y<1: return
	var area=Rect2(Vector2.ZERO,view)
	if OS.has_feature("mobile") and DisplayServer.get_name()!="headless":
		var screen_size=Vector2(DisplayServer.screen_get_size())
		var safe=Rect2(DisplayServer.get_display_safe_area())
		if safe.has_area() and screen_size.x>0 and screen_size.y>0:
			area=area.intersection(Rect2(safe.position*view/screen_size,safe.size*view/screen_size))
			if not area.has_area(): area=Rect2(Vector2.ZERO,view)
	var factor=minf(area.size.x/DESIGN.x,area.size.y/DESIGN.y)
	panel.scale=Vector2.ONE*factor
	panel.position=(area.position+(area.size-DESIGN*factor)/2).max(Vector2.ZERO)

func heading(title: String,tag: String) -> void:
	text_line(content,title,1080,26,402,110,43)
	text_line(content,tag,930,147,552,44,21,AMBER,true)
	plate(content,Rect2(925,207,557,2),Color("#675b37"))

func row_buttons(labels: Array,active: int,y: int,is_map: bool) -> void:
	var w=179
	for i in range(labels.size()):
		var cb=select_map_index.bind(i) if is_map else select_mode_index.bind(i)
		key(content,("map" if is_map else "mode")+str(i),labels[i],925+i*189,y,w,85,cb,active==i,is_map,20 if is_map else 23)

func select_map_index(index: int) -> void:
	map_index=index
	show_page(page)

func select_mode_index(index: int) -> void:
	mode_index=index
	show_page(page)

func connect_manual() -> void:
	if busy or page!="client": return
	address.release_focus()
	saved_ip=address.text.strip_edges()
	game.start_client(saved_ip)

func go_back() -> void:
	if game.waiting:
		game.end_session("")
	game.lookup.stop()
	if page in ["host","client"]: show_page("multi")
	else: show_page("home")

func show_page(target: String) -> void:
	if page=="client": game.lookup.stop()
	address.release_focus()
	busy=false
	status.text=""
	page=target
	address.visible=target=="client"
	shortcuts.visible=target=="home"
	deck.visible=not shortcuts.visible
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	for id in buttons.keys():
		if id not in ["back","character","multi","play","profile"]: buttons.erase(id)
	preview=null
	model=null
	match page:
		"play":
			heading("شروع بازی","01    /    OFFLINE")
			key(content,"mission","مأموریت انفرادی",925,248,557,105,game.start_operation,true,false,33)
			text_line(content,"به برج رادیویی برس و اطلاعات را برگردان.",925,363,557,77,22)
			text_line(content,"نقشهٔ تمرین",925,455,557,70,26,AMBER)
			row_buttons(["Relay Cay","Green Refuge","Tidal Watch"],map_index,535,true)
			key(content,"train","تمرین تیراندازی",925,658,557,92,func(): game.start_training(MAPS.IDS[map_index]))
		"multi":
			heading("مولتی‌پلیر","02    /    LOCAL NETWORK")
			text_line(content,"با گوشی میزبان هات‌اسپات را روشن کن.",925,246,557,74,25)
			key(content,"host","Host",925,329,557,104,show_page.bind("host"),true,true,37)
			text_line(content,"با گوشی‌های دیگر به همان شبکه وصل شو.",925,477,557,74,24)
			key(content,"client","Client",925,562,557,104,show_page.bind("client"),false,true,37)
			status.text="تا ۸ بازیکن روی یک شبکه، بدون نیاز به اینترنت"
		"host":
			heading("میزبان","HOST    /    LAN")
			text_line(content,"نقشه",925,228,557,65,27,AMBER)
			row_buttons(["Relay Cay","Green Refuge","Tidal Watch"],map_index,305,true)
			text_line(content,"نوع مسابقه",925,405,557,75,27,AMBER)
			row_buttons(["انفرادی","تیم دو نفره","تیم چهار نفره"],mode_index,487,false)
			key(content,"start_host","ساخت مسابقه",925,620,557,99,func(): game.start_host(mode_index,game.PORT,MAPS.IDS[map_index]),true,false,33)
			status.text="بعد از ساخت مسابقه، دیگران از بخش مهمان وارد شوند."
		"client":
			heading("مهمان","CLIENT    /    LAN")
			text_line(content,"اتصال خودکار یا ورود با نشانی میزبان",925,233,557,88,26)
			address.text=saved_ip
			key(content,"manual","اتصال با نشانی",925,476,557,94,connect_manual,true)
			key(content,"scan","جست‌وجوی دوباره",925,609,557,86,game.search_host)
			game.search_host()
		"character":
			selected=game.outfit
			plate(content,Rect2(0,0,874,864),Color(0.018,0.027,0.04,0.83))
			heading("تغییر کاراکتر","03    /    CHARACTER")
			for i in range(P.NAMES.size()):
				key(content,"outfit"+str(i),P.NAMES[i],925,242+96*i,557,81,choose.bind(i))
			key(content,"save","تأیید و بازگشت",925,654,557,98,save_choice,true)
			text_line(content,"برای چرخاندن کاراکتر روی آن بکش.",70,769,560,60,21)
			choose(selected)

func save_choice() -> void:
	if P.save(selected,profile_path)!=OK:
		status.text="ذخیره انجام نشد. فضای گوشی را بررسی کن."
		return
	game.outfit=selected
	update_badge()
	show_page("home")

func update_badge() -> void:
	for c in badge.get_children(): c.queue_free()
	if game.outfit==0: return
	plate(badge,Rect2(173,773,129,32),Color("#24211e"))
	text_line(badge,P.NAMES[game.outfit],170,756,106,65,23,AMBER).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	plate(badge,Rect2(43,736,96,72),INK)
	show_model(badge,game.outfit,true)

func choose(i: int) -> void:
	selected=i
	for j in range(P.NAMES.size()):
		var btn=buttons["outfit"+str(j)]
		btn.add_theme_stylebox_override("normal",style(Color("#453820") if i==j else Color("#202526"),AMBER if i==j else Color("#645635"),3 if i==j else 1))
		btn.add_theme_color_override("font_color",AMBER if i==j else WHITE)
	status.text=P.KIT[i]
	if is_instance_valid(preview): preview.queue_free()
	show_model(content,i,false)

func show_model(parent: Control,id: int,portrait: bool) -> void:
	var wrap=SubViewportContainer.new()
	if portrait: at(parent,wrap,43,736,96,72)
	else: at(parent,wrap,93,40,690,715)
	var world=SubViewport.new()
	world.transparent_bg=true
	world.own_world_3d=true
	world.size=Vector2i(wrap.size)
	wrap.add_child(world)
	world.render_target_update_mode=SubViewport.UPDATE_ONCE if portrait else SubViewport.UPDATE_WHEN_VISIBLE
	var cam=Camera3D.new()
	cam.position=Vector3(0,1.58,2) if portrait else Vector3(0,1.05,3.55)
	cam.fov=13 if portrait else 33
	cam.rotation.x=-0.04 if not portrait else 0.0
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("#c1cee1")
	cam.environment.ambient_light_energy=0.68
	world.add_child(cam)
	for k in range(2):
		var light=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-35,-38,0) if k==0 else Vector3(-18,145,0)
		light.light_energy=1.4 if k==0 else 2.2
		light.light_color=Color("#fff1d2") if k==0 else AMBER
		world.add_child(light)
	var avatar=V.character(0,id)
	world.add_child(avatar)
	avatar.rotation.y=PI+0.28 if portrait else PI-0.64
	if not portrait:
		var rifle=MODEL.world_weapon(0)
		avatar.get_node("Upper").add_child(rifle)
		rifle.position=Vector3(0.1,0.13,-0.39)
		rifle.scale=Vector3.ONE*0.86
		model=avatar
		preview=wrap
		turn=0

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or page!="character" or not is_instance_valid(model): return
	if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var p=panel.get_global_transform().affine_inverse()*e.position
		if p.x<870:
			model.rotation.y+=e.relative.x*0.01
			turn=3.0

func _process(dt: float) -> void:
	if page=="character" and is_visible_in_tree() and is_instance_valid(model):
		turn=maxf(0,turn-dt)
		if turn<=0: model.rotation.y+=dt*0.21
