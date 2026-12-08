extends CharacterBody3D

var speed
const WALK_SPEED = 5.0
const SPRINT_SPEED = 8.0
const JUMP_VELOCITY = 4.8
const SENSITIVITY = 0.004
const HEAD_STAGGER = 8.0

# Bob variables
const BOB_FREQ = 1.5
const BOB_AMP = 0.018
var t_bob = 0.0

# FOV variables
const BASE_FOV = 75.0
const FOV_CHANGE = 1.5

# Gravity
var gravity = 9.8

#bullet
var bullet = load("res://bullet.tscn")

#footsteps
var _step_accum := 0.0

#mouse capture
var _capture_grace := 0.0
var _look_active := false



signal player_hit()

@onready var head = $Node3D
@onready var camera = $Node3D/Camera3D
@onready var gun_anim = $Node3D/Camera3D/Weapon/AnimationPlayer
@onready var gun_barrel = $Node3D/Camera3D/Weapon/RayCast3D


func _ready():
	speed = WALK_SPEED  # Initialize speed
	add_to_group("player")  # lets enemies find the player reliably
	# Start with a free cursor: browsers only grant pointer lock during a click,
	# and on desktop this means the mouse is never trapped in the window.
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _input(event):
	# Mouse look. Driven by our own flag rather than Input.get_mouse_mode(),
	# because on the web the browser can hold the pointer lock even when Godot
	# has not registered it yet.
	if event is InputEventMouseMotion and _look_active:
		head.rotate_y(-event.relative.x * SENSITIVITY)
		camera.rotate_x(-event.relative.y * SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-40), deg_to_rad(60))
		return

	# Click anywhere in the game to grab the mouse.
	if event is InputEventMouseButton and event.pressed:
		if not _look_active:
			_start_look()
		return

	# Esc always gives the cursor back.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
			_stop_look()


func _start_look() -> void:
	_look_active = true
	_capture_grace = 0.15
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _stop_look() -> void:
	_look_active = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _physics_process(delta):
	if _capture_grace > 0.0:
		_capture_grace -= delta

	# Check if the shoot button is being held down
	if _look_active and _capture_grace <= 0.0 and Input.is_action_pressed("shoot"):
		# Only shoot if the gun animation is not already playing (prevents firing too fast)
		if !gun_anim.is_playing():
			gun_anim.play("shoot")
			Sfx.play("shoot", -3.0, randf_range(0.94, 1.06))
			
			# Create a new bullet instance
			var instance = bullet.instantiate()
			
			# Set the bullet's position and direction based on the gun barrel
			instance.position = gun_barrel.global_position
			
			# Ensure the bullet's forward direction matches the gun barrel's
			instance.global_transform = gun_barrel.global_transform
			
			# Add the bullet to the scene (e.g., to a dedicated bullets node or scene root)
			get_tree().root.add_child(instance)
	else:
		# If the shoot button is not pressed, stop the animation if necessary
		if gun_anim.is_playing():
			gun_anim.stop()
		
	
			
			
	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Handle Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	
	# Handle Sprint
	if Input.is_action_pressed("sprint"):
		speed = SPRINT_SPEED
	else:
		speed = WALK_SPEED

	# Get input direction and handle movement
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var direction = (head.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if is_on_floor():
		if direction:
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
		else:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * 7.0)
			velocity.z = lerp(velocity.z, direction.z * speed, delta * 7.0)
	else:
		velocity.x = lerp(velocity.x, direction.x * speed, delta * 3.0)
		velocity.z = lerp(velocity.z, direction.z * speed, delta * 3.0)
	
	# Head bobbing
	t_bob += delta * velocity.length() * float(is_on_floor())
	camera.transform.origin = _headbob(t_bob)
	
	# FOV adjustment
	var velocity_clamped = clamp(velocity.length(), 0.5, SPRINT_SPEED * 2)
	var target_fov = BASE_FOV + FOV_CHANGE * velocity_clamped
	camera.fov = lerp(camera.fov, target_fov, delta * 8.0)
	
	move_and_slide()
	_play_footsteps(delta)


## Footsteps play every few metres walked, with a little pitch variation.
func _play_footsteps(delta: float) -> void:
	if not is_on_floor() or velocity.length() < 0.5:
		_step_accum = 0.0
		return

	_step_accum += velocity.length() * delta
	var stride := 2.6 if speed < SPRINT_SPEED else 3.4
	if _step_accum >= stride:
		_step_accum = 0.0
		Sfx.play("footstep_%d" % (randi() % 3 + 1), -13.0, randf_range(0.92, 1.08))

func _headbob(time) -> Vector3:
	var pos = Vector3.ZERO
	pos.y = sin(time * BOB_FREQ) * BOB_AMP
	pos.x = cos(time * BOB_FREQ / 2) * BOB_AMP
	return pos

func _hit(dir: Vector3):
	emit_signal("player_hit")
	Sfx.play("player_hit", -2.0, randf_range(0.95, 1.05))
	print("Player hit signal emitted")
	velocity += dir * HEAD_STAGGER
