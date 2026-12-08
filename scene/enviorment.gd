extends Node3D

@onready var player = $Player
@onready var hit_react = $UI/ColorRect
@onready var navigation_region = $NavigationRegion3D
@onready var spawns = $NavigationRegion3D/Spawns

var enemy_scene = load("res://jolien.tscn")
var instance

func _ready():
	randomize()
	spawn_enemy()

func _physics_process(_delta):
	if player:
		get_tree().call_group("enemies", "update_target_location", player.global_transform.origin)

func _on_player_player_hit():
	hit_react.visible = true
	await get_tree().create_timer(0.2).timeout
	hit_react.visible = false

func _get_random_child(parent_node):
	var random_id = randi() % parent_node.get_child_count()
	return parent_node.get_child(random_id)

func _on_timer_timeout():
	spawn_enemy()

func spawn_enemy():
	var spawn_point = _get_random_child(spawns).global_position
	instance = enemy_scene.instantiate()
	instance.position = spawn_point
	navigation_region.add_child(instance)
	
	# Ensure the enemy faces the player
	instance.look_at(player.global_transform.origin, Vector3.UP)
	
