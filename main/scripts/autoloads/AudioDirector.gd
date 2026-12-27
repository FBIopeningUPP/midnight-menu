extends Node

var _music_player: AudioStreamPlayer
var _sfx_player: Array[AudioStreamPlayer] = []

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	add_child(_music_player)
	
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_player.append(p)

func play_sfx(stream: AudioStream, pitch_jitter: float = 0.05) -> void:
	if stream == null:
		return 
	for p in _sfx_player:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = randf_range(1 - pitch_jitter, 1 + pitch_jitter)
			p.play()
			return

const SFX_DIR := "res://assets/audio/sfx/cafe/"
const MUSIC_DIR := "res://assets/audio/music/"

var _cache: Dictionary = {}

func play_sfx_id(id: String, pitch_jitter: float = 0.05) -> void:
	var path := SFX_DIR + id + ".wav"
	if not _cache.has(path):
		if not ResourceLoader.exists(path):
			return
		_cache[path] = load(path)
	play_sfx(_cache[path], pitch_jitter)

func play_music_id(id: String, volume_db: float = -8.0) -> void:
	var path := MUSIC_DIR + id + ".ogg"
	if not _cache.has(path):
		if not ResourceLoader.exists(path):
			return
		_cache[path] = load(path)
	play_music(_cache[path], volume_db)

func play_music(stream: AudioStream, volume_db: float = -8.0) -> void:
	if stream == null:
		return
	if _music_player.stream == stream and _music_player.playing:
		_music_player.volume_db = volume_db
		return
	_music_player.stream = stream
	_music_player.volume_db = volume_db
	_music_player.play()
