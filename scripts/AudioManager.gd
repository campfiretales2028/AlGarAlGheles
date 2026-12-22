extends Node
## AudioManager — Autoload for ElevenLabs Arabic voices and pooled cartoon SFX.
## Automatically loads files from res://assets/audio/voices/ and res://assets/audio/sfx/.
## Gracefully skips missing audio files so the game runs cleanly before voices are recorded.

const VOICE_DIR := "res://assets/audio/voices/"
const SFX_DIR := "res://assets/audio/sfx/"
const SFX_POOL_SIZE := 6

var music := AudioStreamPlayer.new()
var _voice_player: AudioStreamPlayer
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
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Master"
	add_child(_voice_player)

	for i: int in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)

func play_voice(voice_id: String, interrupt: bool = true) -> bool:
	var stream := _load_audio_stream(VOICE_DIR, voice_id, _voice_cache)
	if stream == null:
		return false
	if _voice_player.playing and not interrupt:
		return false
	_voice_player.stop()
	_voice_player.stream = stream
	_voice_player.play()
	return true

func play_sfx(sfx_id: String) -> bool:
	var stream := _load_audio_stream(SFX_DIR, sfx_id, _sfx_cache)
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
	_voice_player.stop()
	for player in _sfx_pool: player.stop()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		silence()
		await get_tree().create_timer(0.4).timeout
		get_tree().quit()
