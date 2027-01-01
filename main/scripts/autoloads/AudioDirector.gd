extends Node

const SFX_DIR := "res://assets/audio/sfx/cafe/"
const MUSIC_DIR := "res://assets/audio/music/"
const SFX_VOICES := 8
const MUSIC_FADE_TIME := 0.3

var _music_players: Array[AudioStreamPlayer] = []
var _active_music_idx: int = 0
var _music_tween: Tween = null
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _cache: Dictionary = {}


func _ready() -> void:
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_music_players.append(player)

	for i in SFX_VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_sfx_players.append(player)


func play_sfx(stream: AudioStream, pitch_jitter: float = 0.05) -> void:
	if stream == null:
		return
	var chosen: AudioStreamPlayer = null
	for player in _sfx_players:
		if not player.playing:
			chosen = player
			break
	if chosen == null:
		chosen = _sfx_players[_next_sfx]
		_next_sfx = (_next_sfx + 1) % _sfx_players.size()
	var jitter_top := maxf(0.01, 1.0 + pitch_jitter)
	var jitter_bottom := maxf(0.01, 1.0 - pitch_jitter)
	chosen.stream = stream
	chosen.pitch_scale = randf_range(jitter_bottom, jitter_top)
	chosen.play()


func play_sfx_id(id: String, pitch_jitter: float = 0.05) -> void:
	var stream := _load_cached(SFX_DIR + id + ".wav")
	if stream != null:
		play_sfx(stream, pitch_jitter)


func play_music_id(id: String, volume_db: float = -8.0) -> void:
	var stream := _load_cached(MUSIC_DIR + id + ".ogg")
	if stream != null:
		play_music(stream, volume_db)


func play_music(stream: AudioStream, volume_db: float = -8.0) -> void:
	if stream == null:
		return
	var from := _music_players[_active_music_idx]
	if from.stream == stream and from.playing:
		from.volume_db = volume_db
		return

	var to_idx := 1 - _active_music_idx
	var to := _music_players[to_idx]
	if _music_tween != null:
		_music_tween.kill()

	to.stream = stream
	to.volume_db = -40.0
	to.play()
	_active_music_idx = to_idx

	_music_tween = create_tween().set_parallel(true)
	if from.playing:
		_music_tween.tween_property(from, "volume_db", -40.0, MUSIC_FADE_TIME * 0.8)
	_music_tween.tween_property(to, "volume_db", volume_db, MUSIC_FADE_TIME)
	_music_tween.chain().tween_callback(func():
		if from != to:
			from.stop()
			from.stream = null
	)


func _load_cached(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	if stream != null:
		_cache[path] = stream
	return stream
