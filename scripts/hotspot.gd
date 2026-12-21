extends RefCounted
## Small UDP rendezvous separate from ENet. No DNS, server or Wi-Fi credentials.
const ASK="VF_FIND_7 "
const OFFER="VF_READY_7 "
var socket: PacketPeerUDP
var host:=false
var token:=""
var port:=0
var targets: Array[String]=[]
var elapsed:=0.0
var resend:=0.0
var lock
var available:=true

static func local(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.contains(":"): return false
	var fields=ip.split(".")
	return ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("127.") or ip.begins_with("169.254.") or (ip.begins_with("172.") and int(fields[1]) in range(16,32))

static func interfaces() -> Array[String]:
	var wifi:Array[String]=[]
	var others:Array[String]=[]
	for net in IP.get_local_interfaces():
		var dev=str(net["name"]).to_lower()
		for ip in net["addresses"]:
			if not local(ip) or ip.begins_with("127."): continue
			if dev.begins_with("wlan") or dev.begins_with("ap") or dev.begins_with("swlan") or dev.begins_with("wifi") or dev.begins_with("softap"):
				wifi.append(ip)
			elif not dev.begins_with("tun") and not dev.begins_with("rmnet") and not dev.begins_with("v4-rmnet"):
				others.append(ip)
	if wifi.is_empty() and others.is_empty():
		for ip in IP.get_local_addresses():
			if local(ip) and not ip.begins_with("127.") and ip not in others:
				others.append(ip)
	return wifi if not wifi.is_empty() else others

static func bind_for(ip: String) -> String:
	for address in interfaces():
		if address.get_slice(".",0)==ip.get_slice(".",0) and address.get_slice(".",1)==ip.get_slice(".",1) and address.get_slice(".",2)==ip.get_slice(".",2):
			return address
	return "0.0.0.0"

func start(serving: bool,game_port: int) -> bool:
	stop()
	host=serving
	available=true
	port=game_port+1
	socket=PacketPeerUDP.new()
	if socket.bind(port if host else 0,"0.0.0.0")!=OK:
		stop()
		return false
	socket.set_broadcast_enabled(true)
	if host and Engine.has_singleton("AndroidRuntime"):
		var context=Engine.get_singleton("AndroidRuntime").getActivity().getApplicationContext()
		if context.checkSelfPermission("android.permission.CHANGE_WIFI_MULTICAST_STATE")==0:
			var wifi=context.getSystemService("wifi")
			if wifi!=null:
				lock=wifi.createMulticastLock("vf:hotspot")
				if lock!=null: lock.acquire()
	if not host:
		elapsed=0.0
		resend=0.0
		token=str(randi())
		targets.assign(["255.255.255.255"])
		for ip in interfaces():
			var broadcast=ip.left(ip.rfind(".")+1)+"255"
			if broadcast not in targets: targets.append(broadcast)
	return true

func stop() -> void:
	if socket!=null: socket.close()
	socket=null
	if lock!=null and lock.isHeld(): lock.release()
	lock=null

func send(ip: String,endpoint: int,msg: String) -> void:
	if socket.set_dest_address(ip,endpoint)==OK: socket.put_packet(msg.to_ascii_buffer())

func poll(dt: float) -> String:
	if socket==null: return ""
	if not host:
		elapsed+=dt
		resend-=dt
		if resend<=0:
			resend=0.82
			for ip in targets: send(ip,port,ASK+token)
	for i in range(mini(16,socket.get_available_packet_count())):
		var data=socket.get_packet()
		var sender=socket.get_packet_ip()
		if data.size()>36 or not local(sender): continue
		var text=data.get_string_from_ascii()
		if host and text.begins_with(ASK):
			var challenge=text.trim_prefix(ASK)
			if challenge.length() in range(1,11) and challenge.is_valid_int():
				send(sender,socket.get_packet_port(),(OFFER if available else "VF_FULL_7 ")+challenge)
		elif not host:
			if text==OFFER+token: return sender
			if text=="VF_FULL_7 "+token: return "full"
	return "timeout" if not host and elapsed>8.0 else ""
