extends RefCounted
## Only the bounded numeric outfit index goes over the network. A team never
## changes on account of clothing, and all four share the same collision shape.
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

static func save(id: int,path: String=FILE) -> Error:
	if not valid(id): return ERR_INVALID_PARAMETER
	var cfg=ConfigFile.new()
	cfg.set_value("profile","outfit",id)
	return cfg.save(path)
