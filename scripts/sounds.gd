extends Node
## Short generated offline effects. No audio files or microphone access.
const RATE=22050
var voices={}
func _ready() -> void:
	for cue in ["shot","hit","hurt","sync","finish","load","pistol","burst","marksman","swap"]:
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
	var duration=0.76 if cue=="finish" else 0.32
	var samples=int(RATE*duration)
	data.resize(samples*2)
	var filtered=0.0
	for i in range(samples):
		var t=float(i)/RATE
		var noise=random.randf_range(-1,1)
		filtered=filtered*0.7+noise*0.3
		var sample=0.0
		match cue:
			"pistol": sample=(filtered+0.52*sin(TAU*164*t)+noise*0.5)*exp(-29*t)
			"burst": sample=(filtered*1.35+0.41*sin(TAU*105*t)+noise*0.24)*exp(-33*t)
			"marksman": sample=(filtered*1.45+0.64*sin(TAU*(60+140*exp(-44*t))*t))*exp(-12*t)+noise*0.52*exp(-62*t)
			"swap": sample=(filtered+0.3*sin(TAU*680*t))*exp(-60*t)
			"shot": sample=(filtered*1.6+0.46*sin(TAU*(82+125*exp(-38*t))*t))*exp(-20*t)+noise*0.3*exp(-90*t)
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
