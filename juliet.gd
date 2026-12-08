extends CharacterBody3D

@onready var nav_agent = $NavigationAgent3D
@onready var player = $"../Player"  # Ensure this path is correct
@onready var anim_tree = $AnimationTree


var SPEED = 3.0
var nav_ready = false
var ATTACK_RANGE = 2.5


func _ready():
	# Delay the initialization slightly to allow the NavigationAgent3D to sync
	await get_tree().create_timer(0.1).timeout
	nav_ready = true

func _physics_process(_delta):
	if nav_ready and not nav_agent.is_navigation_finished():  # Ensure navigation is ready and active
		var current_location = global_transform.origin
		var next_location = nav_agent.get_next_path_position()  # Get the next position
		var direction = (next_location - current_location).normalized()
		var target_velocity = direction * SPEED

		if player:
			look_at(Vector3(player.global_transform.origin.x, global_transform.origin.y, player.global_transform.origin.z), Vector3.UP)
			anim_tree.set("parameters/conditions/attack",_target_in_range())
			anim_tree.set("parameters/conditions/run",!_target_in_range())

		velocity = velocity.move_toward(target_velocity, 0.25)  # Smoothly move towards the target velocity
		move_and_slide()

func update_target_location(target_location: Vector3):
	if nav_ready:
		nav_agent.target_position = target_location


func _target_in_range():
	return global_position.distance_to(player.global_position) < ATTACK_RANGE
