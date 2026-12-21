extends Control
## Artwork and hit targets share the same 1536 by 864 reference frame.
const ART=preload("res://interface/frontier.webp")
const FONT=preload("res://interface/NotoSansArabic-Bold.ttf")
const ROSTER=preload("res://textures/scouts.webp")
const ARMS=preload("res://scripts/armory.gd")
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
var cloth_id:=0
var hat_id:=0
var tint_id:=0
var handle: LineEdit
var mixed: FontVariation
var style_code: int:
	get: return P.pack(cloth_id,hat_id,tint_id)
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
var close_up:=false
var inspect_arm:=-1
var counter: Label
var hat_label: Label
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
	mixed=FontVariation.new()
	mixed.base_font=FONT
	mixed.fallbacks=[ThemeDB.fallback_font]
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
			cloth_id=game.colors&7
			hat_id=(game.colors>>3)&7
			tint_id=game.colors>>6
			close_up=false
			inspect_arm=-1
			plate(content,Rect2(0,0,874,864),Color(0.022,0.049,0.063,0.94))
			plate(content,Rect2(52,57,6,51),AMBER)
			counter=text_line(content,"",78,53,562,51,25,AMBER,true)
			counter.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
			text_line(content,"تغییر کاراکتر",1079,26,403,110,42)
			text_line(content,"تغییر نام",1300,148,182,66,25,AMBER)
			handle=LineEdit.new()
			handle.name="PlayerName"
			handle.max_length=16
			handle.add_theme_font_override("font",mixed)
			handle.add_theme_font_size_override("font_size",26)
			handle.text=game.nickname
			handle.alignment=HORIZONTAL_ALIGNMENT_CENTER
			handle.text_direction=Control.TEXT_DIRECTION_AUTO
			handle.add_theme_stylebox_override("normal",style(Color("#181d20"),Color("#806d43")))
			handle.add_theme_stylebox_override("focus",style(Color("#151c1c"),AMBER))
			handle.select_all_on_focus=true
			at(content,handle,925,146,394,68)
			handle.mouse_filter=Control.MOUSE_FILTER_STOP
			handle.text_submitted.connect(func(_value): handle.release_focus())
			for i in range(P.COUNT):
				var tile=key(content,"outfit"+str(i),"",925+141*(i%4),235+135*(i/4),132,126,choose.bind(i))
				portrait_cell(tile,i,6,6,120,114)
			for row in range(2):
				var y=515+row*148
				var kind="cloth" if row==0 else "tint"
				text_line(content,"رنگ لباس" if row==0 else "رنگ کلاه",1351,y,131,55,22,AMBER)
				for i in range(P.DYES.size()):
					key(content,kind+str(i),"",925+61*i,y,54,55,pick.bind(kind,i))
			text_line(content,"مدل کلاه",1351,587,131,58,22,AMBER)
			key(content,"prior","‹",925,587,90,58,spin_hat.bind(-1),false,true,34)
			key(content,"next","›",1255,587,90,58,spin_hat.bind(1),false,true,34)
			hat_label=text_line(content,"",1018,583,233,67,23,WHITE)
			hat_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			key(content,"save","ذخیره و بازگشت",925,748,557,78,save_choice,true)
			key(content,"closer","نمای نزدیک",78,751,220,70,zoom_model,false,false,22)
			key(content,"examine","نمای سلاح",315,751,220,70,examine,false,false,22)
			key(content,"reset","رنگ اصلی",552,751,220,70,reset_color,false,false,22)
			refresh_model()

func portrait_cell(parent,id: int,x: int,y: int,w: int,h: int) -> void:
	var atlas=AtlasTexture.new()
	atlas.atlas=ROSTER
	atlas.region=Rect2(384*(id%4)+22,512*(id/4),340,340.0*h/w)
	atlas.filter_clip=true
	var art=TextureRect.new()
	art.texture=atlas
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	at(parent,art,x,y,w,h)

func spin_hat(dir: int) -> void:
	pick("hat",posmod(hat_id+dir,P.COUNT))

func reset_color() -> void:
	cloth_id=0
	tint_id=0
	hat_id=selected
	inspect_arm=-1
	refresh_model()

func zoom_model() -> void:
	if inspect_arm>=0: close_up=false
	else: close_up=not close_up
	inspect_arm=-1
	refresh_model()

func examine() -> void:
	inspect_arm+=1
	if inspect_arm>=ARMS.NAMES.size(): inspect_arm=-1
	close_up=false
	refresh_model()

func save_choice() -> void:
	var nickname=P.clean(handle.text)
	if P.save(selected,profile_path,nickname,style_code)!=OK:
		status.text="ذخیره انجام نشد."
		return
	game.outfit=selected
	game.nickname=nickname
	game.colors=style_code
	update_badge()
	show_page("home")

func update_badge() -> void:
	for c in badge.get_children(): c.queue_free()
	plate(badge,Rect2(177,737,199,69),Color("#171915"))
	var who=text_line(badge,game.nickname,183,728,184,55,22,WHITE)
	who.add_theme_font_override("font",mixed)
	who.text_direction=Control.TEXT_DIRECTION_AUTO
	who.clip_text=true
	who.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	who.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	text_line(badge,"VF   /   %02d" % (game.outfit+1),184,767,148,39,17,AMBER,true).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	plate(badge,Rect2(43,736,96,72),INK)
	portrait_cell(badge,game.outfit,44,733,94,78)

func pick(section: String,i: int) -> void:
	inspect_arm=-1
	match section:
		"cloth": cloth_id=i
		"hat": hat_id=i
		"tint": tint_id=i
	refresh_model()

func choose(i: int) -> void:
	selected=i
	reset_color()

func refresh_model() -> void:
	hat_label.text=P.HATS[hat_id]
	counter.text="VF     /     %02d     —     08" % (selected+1) if inspect_arm<0 else "ZAGROS     /     "+ARMS.NAMES[inspect_arm]
	buttons.closer.text="کاراکتر" if inspect_arm>=0 else ("نمای کامل" if close_up else "نمای نزدیک")
	buttons.examine.text="نمای سلاح" if inspect_arm<0 else ("سلاح بعدی" if inspect_arm<4 else "بازگشت")
	for kind in ["outfit","cloth","tint"]:
		var active={"outfit":selected,"hat":hat_id,"cloth":cloth_id,"tint":tint_id}[kind]
		var swatch=kind in ["cloth","tint"]
		for i in range(P.DYES.size() if swatch else P.COUNT):
			var btn=buttons[kind+str(i)]
			var bg=P.DYES[i] if swatch else (Color("#453820") if i==active else Color("#202526"))
			var border=AMBER if i==active else Color("#685c45")
			var frame=style(bg,border,4 if i==active else 1)
			frame.set_corner_radius_all(5)
			if swatch:
				frame.set_corner_radius_all(7)
				btn.text="•" if i==active else ("↺" if i==0 else "")
				btn.add_theme_font_override("font",ThemeDB.fallback_font)
			for state in ["normal","hover","pressed"]: btn.add_theme_stylebox_override(state,frame)
			for k in ["font_color","font_hover_color","font_pressed_color"]:
				btn.add_theme_color_override(k,(INK if i==0 else WHITE) if swatch else (AMBER if i==active else WHITE))
	if is_instance_valid(preview): preview.queue_free()
	show_model(content,selected,false)

func show_model(parent: Control,id: int,portrait: bool) -> void:
	var wrap=SubViewportContainer.new()
	if portrait: at(parent,wrap,43,736,96,72)
	else: at(parent,wrap,78,48,718,692)
	var world=SubViewport.new()
	world.transparent_bg=true
	world.own_world_3d=true
	world.size=Vector2i(wrap.size)
	wrap.add_child(world)
	world.render_target_update_mode=SubViewport.UPDATE_ONCE if portrait else SubViewport.UPDATE_WHEN_VISIBLE
	var cam=Camera3D.new()
	cam.position=Vector3(0,1.38,1.7) if close_up else Vector3(0,0.908,3.31)
	cam.fov=33
	cam.rotation.x=-0.022 if close_up else 0.0
	world.msaa_3d=Viewport.MSAA_2X
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("#c1cee1")
	cam.environment.ambient_light_energy=0.77
	world.add_child(cam)
	for k in range(2):
		var light=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-35,-38,0) if k==0 else Vector3(-18,145,0)
		light.light_energy=1.08 if k==0 else 1.65
		light.light_color=Color("#fff1d2") if k==0 else AMBER
		world.add_child(light)
	if inspect_arm>=0:
		model=Node3D.new()
		world.add_child(model)
		var arm=MODEL.world_weapon(inspect_arm)
		model.add_child(arm)
		arm.position.z=[0.116,0.06,0.178,0.216,0.069][inspect_arm]
		arm.position.y=[0.05,0.05,0.045,0.0,0.03][inspect_arm]
		cam.position=Vector3(0,0.045,[2.0,0.72,2.19,2.42,0.96][inspect_arm])
		model.rotation.y=PI/2-0.12
		preview=wrap
		turn=1.6
		return
	var avatar=V.character(0,id,style_code)
	world.add_child(avatar)
	avatar.rotation.y=PI-0.20
	if not portrait:
		var rifle=MODEL.world_weapon(0)
		avatar.get_node("Upper").add_child(rifle)
		rifle.position=Vector3(0.099,0.092,-0.40)
		rifle.rotation.x=-0.09
		rifle.scale=Vector3.ONE*0.86
		model=avatar
		preview=wrap
		turn=1.6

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
		if turn<=0: model.rotation.y+=dt*(0.39 if inspect_arm>=0 else 0.18)
