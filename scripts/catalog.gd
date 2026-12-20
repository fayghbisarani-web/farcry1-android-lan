extends RefCounted
## Add JSON entries here for new, bundled maps. IDs and content digests are part
## of the LAN handshake. All peers must have the same protocol and map content.
const IDS = ["relay_cay", "green_refuge", "tidal_watch"]

static func path(id: String) -> String:
	return "res://maps/" + id + ".json" if id in IDS else ""

static func read_map(id: String) -> Dictionary:
	var file=path(id)
	if file.is_empty() or not FileAccess.file_exists(file):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not data is Dictionary: return {}
	if str(data.get("id",""))!=id or not data.has("spawn_points") or data["spawn_points"].size()!=8:
		return {}
	return data

static func digest(id: String) -> String:
	var file=path(id)
	if file.is_empty(): return ""
	return FileAccess.get_sha256(file)
