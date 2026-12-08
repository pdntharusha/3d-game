extends Node

## Global audio manager (autoload "Sfx").
##
## Sfx.play("shoot")                     -> 2D, non-positional
## Sfx.play_at("impact", global_position) -> 3D, positional
## Sfx.play_music()                       -> starts the ambient loop
##
## Sounds are pooled, so overlapping shots/hits never cut each other off.

const SOUND_PATHS := {
	"shoot": "res://audio/sfx_shoot.wav",
	"impact": "res://audio/sfx_impact.wav",
	"enemy_hit": "res://audio/sfx_enemy_hit.wav",
	"enemy_death": "res://audio/sfx_enemy_death.wav",
	"player_hit": "res://audio/sfx_player_hit.wav",
	"swing": "res://audio/sfx_swing.wav",
	"footstep_1": "res://audio/sfx_footstep_1.wav",
	"footstep_2": "res://audio/sfx_footstep_2.wav",
	"footstep_3": "res://audio/sfx_footstep_3.wav",
}

const MUSIC_PATH := "res://audio/music_town.ogg"
const POOL_2D := 8
const POOL_3D := 24

var _sounds: Dictionary = {}
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _next_2d := 0
var _next_3d := 0
var _music: AudioStreamPlayer


func _ready() -> void:
	for key in SOUND_PATHS:
		var stream := load(SOUND_PATHS[key])
		if stream != null:
			_sounds[key] = stream

	for i in POOL_2D:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_pool_2d.append(player)

	for i in POOL_3D:
		var player_3d := AudioStreamPlayer3D.new()
		player_3d.unit_size = 12.0
		player_3d.max_distance = 70.0
		player_3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(player_3d)
		_pool_3d.append(player_3d)

	_music = AudioStreamPlayer.new()
	_music.volume_db = -14.0
	add_child(_music)


## Plays a non-positional sound (player weapon, footsteps, UI).
func play(sound: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _sounds.has(sound) or _pool_2d.is_empty():
		return
	var player := _pool_2d[_next_2d]
	_next_2d = (_next_2d + 1) % _pool_2d.size()
	player.stream = _sounds[sound]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


## Plays a positional sound in the 3D world (impacts, enemies).
func play_at(sound: String, position: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _sounds.has(sound) or _pool_3d.is_empty():
		return
	var player := _pool_3d[_next_3d]
	_next_3d = (_next_3d + 1) % _pool_3d.size()
	player.global_position = position
	player.stream = _sounds[sound]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func play_music(volume_db: float = -14.0) -> void:
	if _music == null:
		return
	if _music.playing:
		return
	var stream := load(MUSIC_PATH)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_music.stream = stream
	_music.volume_db = volume_db
	_music.play()


func stop_music() -> void:
	if _music != null:
		_music.stop()
