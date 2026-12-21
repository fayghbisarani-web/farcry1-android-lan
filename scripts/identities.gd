extends RefCounted
## Names are validated on both sides. Cosmetic variants never change hitboxes.
const NAMES=["آراس","روژ","سوران","باران"]
const KIT=["کلاه لبه‌دار و دستمال گردن","کلاه رزمی و زره کویری","شنل و پوشش جنگلی","کلاه بره و لباس سرمه‌ای"]
const UNIFORM=[Color("#514b38"),Color("#cba36c"),Color("#436752"),Color("#344866")]
const ARMOR=[Color("#332e28"),Color("#675443"),Color("#2a4036"),Color("#222e40")]
const BELT=[Color("#967342"),Color("#968163"),Color("#798351"),Color("#667682")]
const GUARD=4
const FILE="user://frontier_outfit.cfg"

static func valid(id: int) -> bool:
	return id>=0 and id<NAMES.size()

static func read(path: String=FILE) -> int:
	var cfg=ConfigFile.new()
	if cfg.load(path)!=OK: return 0
	var n=cfg.get_value("profile","outfit",0)
	if typeof(n)!=TYPE_INT or not valid(n): return 0
	return n

const DYES=[Color("#e5d7b4"),Color("#486440"),Color("#b68554"),Color("#275579"),Color("#973739"),Color("#50485b"),Color("#263334")]
const HATS=["لبه‌دار","رزمی","هود","بره"]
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
	return cloth+hat*8+tint*32

static func look(id: int,style: int) -> int:
	if style<0 or style>=224 or (style&7)>=DYES.size():
		return pack(0,clampi(id,0,3),0)
	return style

static func cloth(id: int,style: int) -> Color:
	var dye=look(id,style)&7
	return UNIFORM[id] if dye==0 else DYES[dye]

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
