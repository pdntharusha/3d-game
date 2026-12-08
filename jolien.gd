extends CharacterBody3D

@onready var nav_agent = $NavigationAgent3D
@onready var player = get_node("/root/enviorment/Player")  # Ensure the correct path
@onready var anim_tree = $AnimationTree

var state_machine
var SPEED = 3.0
var nav_ready = false
var ATTACK_RANGE = 2.5
var HEALTH = 6

func _ready():
	await get_tree().create_timer(0.5).timeout
	nav_ready = true
	state_machine = anim_tree.get("parameters/playback")

func _physics_process(_delta):
	# Only move if the enemy's health is greater than 0
	if HEALTH > 0 and player and nav_ready:
		# Continuously update the target position to the player's current position
		nav_agent.target_position = player.global_transform.origin
		
		# Get the next location from the navigation agent
		var current_location = global_transform.origin
		var next_location = nav_agent.get_next_path_position()

		if next_location != current_location:
			var direction = (next_location - current_location).normalized()
			var target_velocity = direction * SPEED
			velocity = velocity.move_toward(target_velocity, 0.25)
			move_and_slide()
		else:
			velocity = Vector3.ZERO  # Stop if there's no movement needed

		# Adjust enemy orientation and attack animation based on proximity to the player
		if player.is_inside_tree():
			look_at(player.global_transform.origin, Vector3.UP)
			anim_tree.set("parameters/conditions/attack", _target_in_range())
			anim_tree.set("parameters/conditions/run2", !_target_in_range())
	else:
		# Stop all movement if health is 0
		velocity = Vector3.ZERO
		move_and_slide()

func update_target_location(target_location: Vector3):
	if nav_ready:
		nav_agent.target_position = target_location

func _target_in_range():
	return player and global_position.distance_to(player.global_transform.origin) < ATTACK_RANGE

func _hit_finished():
	if player and global_position.distance_to(player.global_transform.origin) < ATTACK_RANGE + 1.0:
		var dir = global_position.direction_to(player.global_transform.origin)
		player._hit(dir)
		print("Player got hit!")

func _on_area_3d_body_part_hit(dam):
	HEALTH -= dam
	if HEALTH <= 0:
		anim_tree.set("parameters/conditions/die", true)
		await get_tree().create_timer(4).timeout
		queue_free()
