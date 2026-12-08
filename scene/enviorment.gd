extends Node3D

## Level controller: spawns enemies at random points inside the navigation
## region and flashes the screen when the player takes a hit.

@export var max_enemies := 6
@export var min_spawn_distance := 14.0
## How long the spawn timer waits between enemies (seconds).
@export var spawn_interval := 6.0

@onready var player = $Player
@onready var hit_react = $UI/ColorRect
@onready var navigation_region = $NavigationRegion3D
@onready var spawns = $NavigationRegion3D/Spawns
@onready var spawn_timer: Timer = $Timer

var enemy_scene = load("res://jolien.tscn")


func _ready() -> void:
	randomize()
	Sfx.play_music()
	if spawn_timer != null:
		spawn_timer.wait_time = spawn_interval
	spawn_enemy()


func _on_player_player_hit() -> void:
	if hit_react == null:
		return
	hit_react.visible = true
	await get_tree().create_timer(0.2).timeout
	hit_react.visible = false


func _on_timer_timeout() -> void:
	spawn_enemy()


func spawn_enemy() -> void:
	if get_tree().get_nodes_in_group("enemies").size() >= max_enemies:
		return

	var spawn_point := _pick_spawn_point()
	if spawn_point == null:
		return

	var instance = enemy_scene.instantiate()
	instance.position = spawn_point.global_position
	navigation_region.add_child(instance)

	# Face the player when spawning, without tilting up/down.
	if player != null:
		var flat_target := Vector3(
			player.global_position.x,
			instance.global_position.y,
			player.global_position.z
		)
		if instance.global_position.distance_squared_to(flat_target) > 0.01:
			instance.look_at(flat_target, Vector3.UP)


## Picks a random spawn point that is not right on top of the player.
func _pick_spawn_point() -> Node3D:
	if spawns == null or spawns.get_child_count() == 0:
		return null

	var fallback: Node3D = spawns.get_child(0)
	if player == null:
		return fallback

	for i in 10:
		var candidate: Node3D = spawns.get_child(randi() % spawns.get_child_count())
		if candidate.global_position.distance_to(player.global_position) >= min_spawn_distance:
			return candidate

	return fallback
