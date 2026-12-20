extends RefCounted
## Compact weapon IDs are shared by pickup placement, simulation and presentation.
enum { RIFLE, PISTOL, LMG, SNIPER }
const NAMES=["RIFLE","PISTOL","LMG","SNIPER"]
const SIZE=[24,12,60,6]
const RELOAD=[1.35,0.93,2.4,1.8]
const DELAY=[0.19,0.31,0.095,1.05]
const DAMAGE=[25,32,18,80]
const ZOOM=[32,38,36,16]
const KICK=[0.65,0.92,0.52,1.24]
const SOUNDS=["shot","pistol","burst","marksman"]
const COLOR=[Color("#76dfc4"),Color("#e9edf4"),Color("#ffb447"),Color("#6edbff")]
const START=3 # rifle and pistol
const ALL=15
# [weapon, world position]. Side paths and sightlines remain clear.
const CACHES={
	"relay_cay":[
		[LMG,Vector3(4,0,25)],[SNIPER,Vector3(-4,0,25)],
		[SNIPER,Vector3(-14,3,1)],[LMG,Vector3(21,0,1)],
		[SNIPER,Vector3(4,0,-23)],[LMG,Vector3(-7,0,-23)]],
	"green_refuge":[
		[LMG,Vector3(-14,0,-16)],[SNIPER,Vector3(10,0,16)],
		[SNIPER,Vector3(-16,0,13)],[LMG,Vector3(16,0,-13)],
		[LMG,Vector3(-6,0,2)],[SNIPER,Vector3(6,0,-2)]],
	"tidal_watch":[
		[LMG,Vector3(-14,0,-13)],[SNIPER,Vector3(14,0,14)],
		[SNIPER,Vector3(-16,0,12)],[LMG,Vector3(16,0,-12)],
		[SNIPER,Vector3(-7,0,-1)],[LMG,Vector3(7,0,1)]]}
