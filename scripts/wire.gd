extends RefCounted
## A fixed 45 bytes per player. Handles are sent separately on roster changes.
const STRIDE=45

static func encode(players: Dictionary,slots: Dictionary) -> PackedByteArray:
	var data=PackedByteArray()
	data.resize(players.size()*STRIDE)
	var offset=0
	for id in players:
		var p=players[id]
		data.encode_u32(offset,id)
		data.encode_u32(offset+4,p.ack+mini(3,maxi(0,p.applied_ticks-1)) if p.ack>0 else 0)
		data.encode_float(offset+8,p.position.x)
		data.encode_float(offset+12,p.position.y)
		data.encode_float(offset+16,p.position.z)
		data.encode_s16(offset+20,roundi(wrapf(p.rotation.y,-PI,PI)*10000.0))
		data.encode_s16(offset+22,roundi(p.pitch*10000.0))
		data.encode_s16(offset+24,roundi(p.velocity.x*100.0))
		data.encode_s16(offset+26,roundi(p.velocity.y*100.0))
		data.encode_s16(offset+28,roundi(p.velocity.z*100.0))
		data.encode_u16(offset+30,p.score)
		data.encode_u16(offset+32,p.deaths)
		data.encode_u16(offset+34,roundi(maxf(0,p.reload_time)*1000.0))
		data[offset+36]=slots[id]|(p.team<<3)
		data[offset+37]=p.health
		data[offset+38]=p.ammo
		data[offset+39]=p.weapon|(p.inventory<<3)
		data[offset+40]=p.outfit|((p.colors>>8)<<3)
		data[offset+41]=p.colors&255
		data[offset+42]=int(p.drowned)|(int(p.crouched)<<1)
		data[offset+43]=p.reports&255
		data[offset+44]=roundi(wrapf(p.incoming,0.0,TAU)*256.0/TAU)&255
		offset+=STRIDE
	return data
