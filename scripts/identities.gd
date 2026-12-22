extends RefCounted
## Names are validated on both sides. Cosmetic variants never change hitboxes.
const COUNT=8
const UNIFORM=[Color("#244570"),Color("#b18c63"),Color("#445232"),Color("#293748"),Color("#b7c5d0"),Color("#66303c"),Color("#c4aa83"),Color("#25212c")]
const ARMOR=[Color("#67573f"),Color("#503628"),Color("#414828"),Color("#1c2536"),Color("#a6a6a6"),Color("#4a2735"),Color("#154845"),Color("#25202e")]
const BELT=[Color("#92764c"),Color("#875a36"),Color("#6a693f"),Color("#414653"),Color("#7f8591"),Color("#6c4030"),Color("#397573"),Color("#ae874c")]
const CAPS=[Color("#98231d"),Color("#5a3624"),Color("#415124"),Color("#222b3a"),Color("#c2cad0"),Color("#993e22"),Color("#95825b"),Color("#22212b")]
const GUARD=8
const FILE="user://frontier_outfit.cfg"

static func valid(id: int) -> bool:
	return id>=0 and id<COUNT

static func read(path: String=FILE) -> int:
	var cfg=ConfigFile.new()
	if cfg.load(path)!=OK: return 0
	var n=cfg.get_value("profile","outfit",0)
	if typeof(n)!=TYPE_INT or not valid(n): return 0
	return n

const DYES=[Color("#e5d7b4"),Color("#486440"),Color("#b68554"),Color("#275579"),Color("#973739"),Color("#50485b"),Color("#263334")]
const HATS=["بِره","لبه‌دار","هود","رزمی","زمستانی","بافت","نقاب‌دار","دستار"]
const DEFAULT_NAME="LAYEQ_8888"

static func clean(txt: String) -> String:
	var name=""
	for ch in txt.left(80):
		var code=ch.unicode_at(0)
		if code<32 or (code>=127 and code<=159) or code in [1564,8203,8206,8207,65279] or (code>=8232 and code<=8238) or (code>=8294 and code<=8297): continue
		name+=ch
	name=name.strip_edges().left(16).strip_edges()
	return name if not name.is_empty() else DEFAULT_NAME

static func pack(cloth: int,hat: int,tint: int) -> int:
	return cloth+hat*8+tint*64

static func look(id: int,style: int) -> int:
	if style<0 or style>=448 or (style&7)>=DYES.size():
		return pack(0,clampi(id,0,7),0)
	return style

static func cloth(id: int,style: int) -> Color:
	var dye=look(id,style)&7
	return UNIFORM[id%COUNT] if dye==0 else DYES[dye]

static func read_details(id: int,path: String=FILE) -> Array:
	var cfg=ConfigFile.new()
	cfg.load(path)
	var style=cfg.get_value("profile","colors",-1)
	return [clean(str(cfg.get_value("profile","name",DEFAULT_NAME))),look(id,style if typeof(style)==TYPE_INT else -1)]

static func save(id: int,path: String=FILE,username:=DEFAULT_NAME,colors: int=-1) -> Error:
	if not valid(id): return ERR_INVALID_PARAMETER
	var cfg=ConfigFile.new()
	cfg.set_value("profile","outfit",id)
	cfg.set_value("profile","name",clean(username))
	cfg.set_value("profile","colors",look(id,colors))
	return cfg.save(path)
