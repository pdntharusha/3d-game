extends CharacterBody3D

@onready var nav_agent = $NavigationAgent3D
@onready var player =  $"../player" # node path

var SPEED = 3.0

func _physics_process(_delta):
	if not nav_agent.is_navigation_finished():  # Check if the navigation is still active
		var current_location = global_transform.origin
		var next_location = nav_agent.get_next_path_position()  # Get the next position
		var direction = (next_location - current_location).normalized()
		var target_velocity = direction * SPEED

		if player:
			look_at(Vector3(player.global_transform.origin.x, global_transform.origin.y, player.global_transform.origin.z), Vector3.UP)

		velocity = velocity.move_toward(target_velocity, 0.25)  # Smoothly move towards the target velocity
		move_and_slide()

func update_target_location(target_location: Vector3):
	nav_agent.target_position = target_location
