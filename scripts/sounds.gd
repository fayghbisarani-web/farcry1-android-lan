extends Node
## Short generated offline effects. No audio files or microphone access.
const RATE=44100
const REPORTS=["shot","pistol","burst","marksman"]
var voices={}
func _ready() -> void:
	for cue in ["shot","hit","hurt","sync","finish","load","pistol","burst","marksman","swap","splash","slash"]:
		var voice=AudioStreamPlayer.new()
		voice.max_polyphony=3
		voice.volume_db=-8
		voice.stream=clip(cue)
		add_child(voice)
		voices[cue]=voice

func clip(cue: String) -> AudioStreamWAV:
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	var data=PackedByteArray()
	var random=RandomNumberGenerator.new()
	random.seed=408
	var index=REPORTS.find(cue)
	var duration=0.76 if cue in ["finish","splash"] else 0.32
	if cue=="slash": duration=0.51
	if index>=0: duration=[0.58,0.44,0.48,0.93][index]
	var samples=int(RATE*duration)
	data.resize(samples*2)
	var filtered=0.0
	var body=0.0
	var prev=0.0
	var tail=PackedFloat32Array()
	tail.resize(samples)
	var base: float=[104.0,164.0,91.0,69.0][maxi(0,index)]
	var damp: float=[17.0,25.0,21.0,11.0][maxi(0,index)]
	var lag=int(RATE*(0.068+index*0.009))
	var bounce=int(RATE*(0.114+index*0.012))
	for i in range(samples):
		var t=float(i)/RATE
		var noise=random.randf_range(-1,1)
		filtered=filtered*0.7+noise*0.3
		var sample=0.0
		body=lerpf(body,filtered,0.065)
		if index>=0:
			# Short transient, low body, mechanical return and two scattered echoes.
			var attack=(noise-prev)*0.46*exp(-155*t)
			var barrel=sin(TAU*(base*t+1.6*(1-exp(-95*t))))*0.37
			var clack=maxf(0,t-0.053-index*0.007)
			var bolt=(noise-filtered)*0.14*exp(-174*clack) if clack>0 else 0.0
			var direct=attack+bolt+((filtered-body)*1.12+body*2.15+barrel)*exp(-damp*t)
			var echo=tail[i-lag]*0.26 if i>=lag else 0.0
			if i>=bounce: echo+=tail[i-bounce]*0.16
			tail[i]=direct+echo
			sample=tanh(tail[i]*1.55)*minf(1,(duration-t)*42)
			prev=noise
			data.encode_s16(i*2,int(sample*28700))
			continue
		match cue:
			"slash":
				var whoosh=exp(-142*pow(t-0.136,2))
				sample=(filtered*0.91+body*1.13)*whoosh+sin(TAU*1665*t)*0.083*exp(-10*t)
			"splash": sample=(body*4+filtered*0.35)*exp(-4*t)+sin(TAU*(390+31*sin(t*49))*t)*0.05*exp(-3*t)
			"swap": sample=(filtered+0.3*sin(TAU*680*t))*exp(-60*t)
			"hit": sample=(sin(TAU*1220*t)+sin(TAU*1660*t))*0.32*exp(-32*t)
			"hurt": sample=(filtered+0.4*sin(TAU*65*t))*exp(-13*t)
			"load": sample=noise*0.5*exp(-65*fmod(t,0.17))
			_:
				var notes=[440,554,659,880]
				var beat=0.19 if cue=="finish" else 0.16
				sample=sin(TAU*notes[mini(3,int(t/beat))]*t)*0.46*exp(-19*fmod(t,beat))
		data.encode_s16(i*2,int(clampf(sample,-1,1)*29800))
	wav.data=data
	return wav

func play_cue(cue: String) -> void:
	if DisplayServer.get_name()!="headless": voices[cue].play()

func distant(pos: Vector3,index: int) -> void:
	if DisplayServer.get_name()=="headless" or index not in range(5): return
	if get_child_count()>34: return
	var source=AudioStreamPlayer3D.new()
	source.stream=voices["slash" if index==4 else REPORTS[index]].stream
	source.unit_size=8.0
	source.max_distance=9.0 if index==4 else 89.0
	source.volume_db=-12.0
	source.max_db=-9
	add_child(source)
	source.position=pos
	source.finished.connect(source.queue_free)
	source.play()
