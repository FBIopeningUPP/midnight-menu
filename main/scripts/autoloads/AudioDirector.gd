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

func play_music(stream: AudioStream, volume_db: float = -8) -> void:
	if stream == null or _music_player.stream == stream:
		return 
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_music_player.stream = stream
	_music_player.volume_db = volume_db
	_music_player.play()

func play_sfx(stream: AudioStream, pitch_jitter: float = 0.05) -> void:
	if stream == null:
		return 
	for p in _sfx_player:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = randf_range(1 - pitch_jitter, 1 + pitch_jitter)
			p.play()
			return
