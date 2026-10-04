extends Node

const MUSIC                   = preload("res://sfx/music.mp3")
const SFX_PLAYER_SHOOTS       = preload("res://sfx/player_shoots.wav")
const SFX_PLAYER_TAKES_DAMAGE = preload("res://sfx/player_takes_damage.wav")
const SFX_PLAYER_DEATH        = preload("res://sfx/player_death.wav")
const SFX_PLAYER_HIT_ENEMY    = preload("res://sfx/player_hit_enemy.wav")
const SFX_ENEMY_TAKES_DAMAGE  = preload("res://sfx/enemy_takes_damage.wav")
const SFX_ENEMY_DEATHS        = [preload("res://sfx/enemy_death.wav"), preload("res://sfx/enemy_death2.wav")]
const SFX_ENEMY_SHOOTS        = preload("res://sfx/enemy_shoots.wav")
const SFX_BULLET_ENV          = preload("res://sfx/bullet_hits_environment.wav")
const SFX_PAUSE               = preload("res://sfx/pause.wav")
const SFX_UNPAUSE             = preload("res://sfx/unpause.wav")
const SFX_PICKUP              = preload("res://sfx/player_pickups_item.wav")
const SFX_WIN                 = preload("res://sfx/win.wav")

@onready var music_player: AudioStreamPlayer = $MusicPlayer

@export_group("Hook Beat Prototype")
@export_range(40.0, 240.0, 1.0) var bpm: float = 120.0
@export_range(-1.0, 1.0, 0.005) var beat_offset: float = 0.0
@export_range(0.0, 0.3, 0.005) var early_buffer: float = 0.20
@export_range(0.0, 0.3, 0.005) var late_grace: float = 0.16
@export_range(0.0, 0.2, 0.005) var perfect_window: float = 0.07
@export_range(-0.3, 0.3, 0.005) var latency_offset: float = 0.0

var _last_song_position: float = 0.0

func _ready() -> void:
	music_player.stream = MUSIC
	music_player.stream.loop = true
	music_player.play()

func song_position() -> float:
	if not music_player.playing:
		return 0.0
	var position := music_player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() + latency_offset
	position = maxf(0.0, position)
	# Audio mixing can report tiny backward jumps. Keep real song loops intact.
	if position < _last_song_position and _last_song_position - position < 0.25:
		position = _last_song_position
	_last_song_position = position
	return position

func beat_interval() -> float:
	return 60.0 / maxf(bpm, 1.0)

func beat_phase(position: float) -> float:
	return fposmod(position - beat_offset, beat_interval()) / beat_interval()

func nearest_beat_offset(position: float) -> float:
	var interval := beat_interval()
	return position - (roundf((position - beat_offset) / interval) * interval + beat_offset)

func play_sfx(stream: AudioStream) -> void:
	var sfx := AudioStreamPlayer.new()
	add_child(sfx)
	sfx.stream = stream
	sfx.play()
	sfx.finished.connect(sfx.queue_free)

func play_enemy_death() -> void:
	play_sfx(SFX_ENEMY_DEATHS[randi() % SFX_ENEMY_DEATHS.size()])
