extends Node

const ARCADE_CUES := ["tracers", "pellet", "engine", "palms", "flyover", "spring"]

var library: Dictionary
var voices: Array[AudioStreamPlayer] = []
var voice := 0
var music: AudioStreamPlayer
const TRACKS := ["01_Magic_World", "02_Contra", "03_Pacman", "04_Racing", "05_Street_Fighter", "06_Shootemup"]
var current_track := -1

func level_music(room: int) -> void:
	var index := (room + 1) % TRACKS.size()
	if music == null or current_track == index:
		return
	var stream := load("res://assets/music/%s.ogg" % TRACKS[index]) as AudioStreamOggVorbis
	if stream != null:
		stream.loop = true
		music.stream = stream
		music.play()
		current_track = index

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var sounds := {
		"cast": [440.0, 155.0, 0.16, 0.30], "seal": [155.0, 440.0, 0.48, 0.52],
		"dash": [270.0, 72.0, 0.22, 0.28], "hit": [112.0, 54.0, 0.22, 0.43],
		"impact": [270.0, 115.0, 0.14, 0.21], "threat": [103.0, 174.0, 0.32, 0.19],
		"graft": [210.0, 780.0, 0.89, 0.41], "rewind": [770.0, 140.0, 1.11, 0.38],
		"clear": [130.0, 370.0, 0.77, 0.33],
		"prism": [182.0, 960.0, 0.46, 0.40], "chain": [680.0, 179.0, 0.51, 0.34],
		"drain": [289.0, 58.0, 0.64, 0.36],
		"signal": [610.0, 420.0, 0.24, 0.24], "rewrite": [125.0, 556.0, 0.71, 0.39],
		"tracers": [355.0, 122.0, 0.42, 0.24, 3], "pellet": [380.0, 730.0, 0.33, 0.22, 2],
		"engine": [73.0, 228.0, 0.72, 0.32], "palms": [157.0, 616.0, 0.48, 0.27],
		"flyover": [552.0, 117.0, 0.67, 0.22], "spring": [236.0, 784.0, 0.32, 0.24, 2],
	}
	for cue in sounds:
		var p: Array = sounds[cue]
		library[cue] = _sweep(p[0], p[1], p[2], p[3], p[4] if p.size() == 5 else 1)
	for i in 7:
		var source := AudioStreamPlayer.new()
		add_child(source)
		voices.append(source)
	music = AudioStreamPlayer.new()
	music.volume_db = -14.0
	add_child(music)
	level_music(-1)

func play(cue: String) -> void:
	if voices.is_empty():
		return
	var player := voices[voice % voices.size()]
	voice += 1
	player.stream = library[cue]
	player.play()

func arcade_attack(slot: int) -> void:
	play(ARCADE_CUES[slot])

func _sweep(start: float, end: float, duration: float, gain: float, pulses := 1) -> AudioStreamWAV:
	var hz := 22050
	var count := int(hz * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var p := float(i) / count
		phase += TAU * lerpf(start, end, p) / hz
		var decay := pow(1.0 - p, 2.3) * minf(p * 38.0, 1.0)
		if pulses > 1:
			var beat := fmod(p * pulses, 1.0)
			decay = minf(beat * 25.0, 1.0) * pow(1.0 - beat, 2.0) * (1.0 - p * 0.28)
		var signal_value := sin(phase) * 0.64 + sin(phase * 2.03) * 0.22 + sin(phase * 3.01) * 0.10
		data.encode_s16(i * 2, int(signal_value * decay * gain * 32766.0))
	return _wave(data, hz)

func _ambience() -> AudioStreamWAV:
	var hz := 16000
	var count := hz * 12
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / hz
		var sway := 0.62 + 0.38 * cos(t * TAU / 12.0)
		var value := sin(t * TAU * 55.0) * 0.22 + sin(t * TAU * 82.4166667) * 0.115
		value += sin(t * TAU * 110.0) * (0.058 + 0.047 * sin(t * TAU / 6.0))
		value += sin(t * TAU * 131.0) * sin(t * TAU / 4.0) * 0.043
		data.encode_s16(i * 2, int(value * sway * 32766.0))
	var wave := _wave(data, hz)
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = count
	return wave

func _wave(data: PackedByteArray, hz: int) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.data = data
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = hz
	return wave

func _exit_tree() -> void:
	if is_instance_valid(music):
		music.stop()
		music.stream = null
	for player in voices:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
