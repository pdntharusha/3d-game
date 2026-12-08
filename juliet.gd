extends CharacterBody3D

## Second enemy type (Juliet) — chases the player and attacks at close range.
## Its AnimationTree only exposes a "run" condition, so combat is driven by
## this script instead of an animation method track.

@export_group("Movement")
@export var speed := 3.0
@export var acceleration := 12.0
@export var turn_speed := 8.0
@export var gravity := 20.0
@export var separation_radius := 1.6
@export var separation_strength := 1.2

@export_group("Combat")
@export var attack_range := 2.5
@export var attack_cooldown := 1.2
@export var damage := 1

var _nav_ready := false
var _attack_cd := 0.0

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var anim_tree: AnimationTree = $AnimationTree

var player: Node3D


func _ready() -> void:
	add_to_group("enemies")
	player = _find_player()

	await get_tree().physics_frame
	await get_tree().physics_frame
	_nav_ready = true


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

	if _attack_cd > 0.0:
		_attack_cd -= delta

	if not _nav_ready or player == null or not is_instance_valid(player):
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		move_and_slide()
		return

	var to_player := player.global_position - global_position
	var in_range := _target_in_range()

	if in_range:
		_face_direction(to_player, delta)
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		_try_attack()
	else:
		nav_agent.target_position = player.global_position
		_move_along_path(delta)

	if anim_tree != null:
		anim_tree.set("parameters/conditions/run", not in_range)

	move_and_slide()


func _move_along_path(delta: float) -> void:
	var next_position := nav_agent.get_next_path_position()
	var direction := next_position - global_position
	direction.y = 0.0

	if direction.length_squared() < 0.01:
		direction = player.global_position - global_position
		direction.y = 0.0

	if direction.length_squared() < 0.01:
		return

	direction = direction.normalized()
	_face_direction(direction, delta)

	var desired := direction * speed + _separation_vector() * separation_strength
	velocity.x = move_toward(velocity.x, desired.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired.z, acceleration * delta)


func _face_direction(direction: Vector3, delta: float) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	var target_yaw := atan2(-flat.x, -flat.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= gravity * delta


func _separation_vector() -> Vector3:
	var push := Vector3.ZERO
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == self or not is_instance_valid(other):
			continue
		var offset: Vector3 = global_position - other.global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance > 0.01 and distance < separation_radius:
			push += offset.normalized() * (1.0 - distance / separation_radius)
	return push


func _target_in_range() -> bool:
	return player != null and is_instance_valid(player) \
		and global_position.distance_to(player.global_position) < attack_range


func _try_attack() -> void:
	if _attack_cd > 0.0:
		return
	_attack_cd = attack_cooldown
	Sfx.play_at("swing", global_position, -5.0, randf_range(0.9, 1.1))
	if player.has_method("_hit"):
		player.call("_hit", global_position.direction_to(player.global_position))


## Kept for compatibility with the group call in enviorment.gd.
func update_target_location(target_location: Vector3) -> void:
	if _nav_ready:
		nav_agent.target_position = target_location


func _find_player() -> Node3D:
	var found := get_tree().get_first_node_in_group("player")
	if found is Node3D:
		return found
	var scene := get_tree().current_scene
	if scene != null:
		found = scene.get_node_or_null("Player")
		if found is Node3D:
			return found
	found = get_node_or_null("/root/enviorment/Player")
	return found as Node3D
