extends Node
## AudioManager — Autoload for ElevenLabs Arabic voices and pooled cartoon SFX.
## Automatically loads files from res://assets/audio/voices/ and res://assets/audio/sfx/.
## Gracefully skips missing audio files so the game runs cleanly before voices are recorded.

const VOICE_DIR := "res://assets/audio/voices/"
const SFX_DIR := "res://assets/audio/sfx/"
const SFX_POOL_SIZE := 6

var music := AudioStreamPlayer.new()
var _voices: Dictionary[String, AudioStreamPlayer] = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _voice_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}

func _ready() -> void:
	muted = GameState.settings.get_value("game","mute",false)
	AudioServer.set_bus_mute(0,muted)
	add_child(music)
	music.stream = preload("res://assets/audio/match.wav")
	music.volume_db = -9
	music.finished.connect(music.play)
	music.play()
	get_tree().auto_accept_quit = false
	for speaker in ["abdo", "bassem"]:
		var channel := AudioStreamPlayer.new()
		add_child(channel)
		_voices[speaker] = channel

	for i: int in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)

func play_voice(voice_id: String, interrupt: bool = true) -> bool:
	var speaker := voice_id.get_slice("_", 0)
	if not _voices.has(speaker):
		return false
	var channel := _voices[speaker]
	if channel.playing and not interrupt:
		return false
	var stream := _load_audio_stream(VOICE_DIR, voice_id, _voice_cache)
	if stream == null:
		channel.stop()
		return false
	channel.stream = stream
	channel.play()
	return true

func speaking(speaker: String) -> bool:
	return _voices[speaker].playing

# Bassem is the listener. Discard unheard lines so returning to the same
# floor never brings back the middle of an old conversation.
func set_abdo_distance(distance: float) -> void:
	var channel := _voices["abdo"]
	if is_inf(distance):
		if channel.playing: channel.stop()
		channel.volume_linear = 0.0
	else:
		channel.volume_db = -0.025 * maxf(0.0, distance - 80.0)

func stop_voices() -> void:
	for channel in _voices.values():
		channel.stop()

func play_sfx(sfx_id: String) -> bool:
	var stream := _load_audio_stream(SFX_DIR, sfx_id, _sfx_cache)
	if stream == null and sfx_id in ["door_open","door_close"]:
		stream = _door_sound(sfx_id == "door_open")
		_sfx_cache[sfx_id] = stream
	if stream == null and NOTES.has(sfx_id):
		stream = _cue(sfx_id)
		_sfx_cache[sfx_id] = stream
	if stream == null or _sfx_pool.is_empty():
		return false
	var player: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	player.stream = stream
	player.play()
	return true

func _load_audio_stream(base_dir: String, base_name: String, cache: Dictionary) -> AudioStream:
	if cache.has(base_name):
		return cache[base_name]

	for ext: String in [".mp3", ".wav", ".ogg"]:
		var full_path: String = base_dir + base_name + ext
		if ResourceLoader.exists(full_path):
			var res: Resource = ResourceLoader.load(full_path)
			if res is AudioStream:
				cache[base_name] = res
				return res

	cache[base_name] = null
	return null
var muted := false

func toggle_sound() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0,muted)
	GameState.settings.set_value("game","mute",muted)
	GameState.settings.save(GameState.SAVE)

# Short synthesized cues, with recorded effects taking precedence.
const NOTES := {
	"alarm":[1250,880,1250,880,1250,880], "pigeons":[480,710,630,950,840,1070],
	"upstairs":[196,247,294,392], "downstairs":[392,294,247,196],
	"click":[650], "sfx_pickup":[659,988,1318], "arm":[440,660,880,1175],
	"sfx_slip":[880,784,660,554,440,330,220,110],
	"sfx_power_off":[392,294,196,98], "sfx_horn":[349,349,277,277,277],
	"sfx_steam":[490,610,810,1010,1210], "glue":[196,247,165,131],
	"sfx_win":[523,659,784,1047,784,1047,1319,1568],
	"loss":[392,370,330,294,196,147], "caught":[294,196,98],
	"hide":[659,440], "alert":[988,784], "tick":[880],
	"laugh":[784,659,784,659,880,784,659,587],
	"boing":[131,196,262,392,587,880],
	"whistle":[1568,1760,1568,1319,1568],
	"stomp":[98,98,73],
	"drumroll":[196,196,196,196,196,196,262,392]
}

func _door_sound(opening: bool) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.mix_rate = 22050
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	bytes.resize(int(sound.mix_rate*(0.32 if opening else 0.26))*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	var phase := 0.0
	for i in range(bytes.size() >> 1):
		var t := float(i)/sound.mix_rate
		var noise := rng.randf_range(-1,1)
		# A spring click, followed by a short metal rattle.
		var u := t - (0.0 if opening else 0.041)
		var sample := 0.0
		if u >= 0:
			sample = (noise*0.4+0.23*sin(TAU*1480*u))*exp(-170*u)
			if u > 0.022:
				sample += (noise*0.18+0.14*sin(TAU*840*u))*exp(-125*(u-0.022))
		if opening:
			phase += TAU*(370-510*t+16*sin(63*t)+noise*23)/sound.mix_rate
			var creak := sin(phase)+0.39*sin(phase*2.03)+0.25*noise
			sample += 0.12*creak*sin(PI*t/0.32)*(0.68+0.32*sin(129*t))
		else:
			sample += 0.41*sin(TAU*106*t)*exp(-25*t)+0.24*sin(TAU*186*t)*exp(-38*t)
			sample += noise*0.35*exp(-120*t)
		bytes.encode_s16(i*2,int(clampf(sample,-1,1)*28000))
	sound.data = bytes
	return sound

func _cue(id: String) -> AudioStreamWAV:
	var notes: Array = NOTES[id]
	var count := 1500 if id in ["click","tick","sfx_slip","sfx_pickup"] else 2800
	var bytes := PackedByteArray()
	bytes.resize(2*count*notes.size())
	for i in notes.size():
		var phase := 0.0
		for j in count:
			var t := float(j)/count
			phase += TAU*notes[i]/22050.0*(1.0-0.45*t if id in ["sfx_slip","caught","sfx_power_off"] else 1.0)
			var wave := sin(phase)+0.23*sin(phase*2.0)
			if id == "sfx_horn": wave += 0.65*sin(phase*1.26)+0.4*sin(phase*3.0)
			bytes.encode_s16(2*(i*count+j),int(5400*wave*minf(1,t*30)*(1-t)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = bytes
	return stream


func silence() -> void:
	music.stop()
	stop_voices()
	for player in _sfx_pool: player.stop()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		silence()
		await get_tree().create_timer(0.4).timeout
		get_tree().quit()
