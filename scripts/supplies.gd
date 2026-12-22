extends Node3D
## Persistent public spawn locations. Hide only gear the local player owns.
const A=preload("res://scripts/armory.gd")
const Gear=preload("res://scripts/equipment.gd")
var caches=[]
var items=[]
var time:=0.0

func setup(map_id: String) -> void:
	caches=A.CACHES[map_id]
	for entry in caches:
		var id=entry[0]
		var stand=Node3D.new()
		add_child(stand)
		stand.position=entry[1]
		var chassis=Gear.new()
		chassis.slab(Vector3(0,0.18,0),Vector3(1.27,0.36,0.62),Gear.INK)
		chassis.slab(Vector3(0,0.37,0),Vector3(1.29,0.06,0.64),A.COLOR[id])
		for side in [-1,1]:
			chassis.slab(Vector3(side*0.45,0.185,0),Vector3(0.12,0.372,0.66),Gear.EDGE)
		var case_mesh=MeshInstance3D.new()
		case_mesh.mesh=chassis.finish()
		stand.add_child(case_mesh)
		var item=Gear.world_weapon(id)
		stand.add_child(item)
		item.position=Vector3(0,0.94,0)
		item.rotation.y=PI/2
		item.scale=Vector3.ONE*1.35
		var text=Label3D.new()
		text.text=A.NAMES[id]+"  +"
		text.modulate=A.COLOR[id]
		text.outline_modulate=Color("#06151b")
		text.outline_size=13
		text.font_size=42
		text.pixel_size=0.007
		text.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		text.position.y=1.56
		text.visibility_range_end=26
		stand.add_child(text)
		items.append([id,stand,item])

func refresh(player,dt: float) -> void:
	time+=dt
	for row in items:
		row[1].visible=not player.owns(row[0])
		if row[1].visible:
			row[2].rotation.y=PI/2+time*0.85
			row[2].position.y=0.95+sin(time*2.7)*0.073
