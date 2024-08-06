extends Node3D

@onready var hit_ret = $UI/HitRect
@onready var spams = $Map/Spams
@onready var navigation_region = $Map/NavigationRegion3D

var zombie = load("res://Scenec/Player.tscn")
var instance

# Called when the node enters the scene tree for the first time.
func _ready():
	randomize()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass


	
func _get_random_child(parent_node):
	var random_id = randi() % parent_node.get_child_count()
	return parent_node.get_child(random_id)
	


#
#
#extends Node3D
#
#@onready var hit_ret = $UI/HitRect
#@onready var spams = $Map/Spams
#@onready var navigation_region = $Map/NavigationRegion3D
#
#var zombie = load("res://Scenec/Player.tscn")
#var instance
#
## Called when the node enters the scene tree for the first time.
#func _ready():
	#randomize()
#
## Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
	#pass
#
#func _on_player_player_hit():
	#hit_rect.visible = true
	#await get_tree().create_timer(0.2).timeout
	#hit_rect.visible = false
	#
	#
#func _get_random_child(parent_node):
	#var random_id = randi() % parent_node.get_child_count()
	#return parent_node.get_child(random_id)
	#
#func _on_zombie_spam_timer_timeout():
	#var spam_point = _get_random_child(spawns).global_position
	#instance = ombie.instantiate()
	#instance.position = spawn_point
	#naviagation_region.add_child(instance)	
