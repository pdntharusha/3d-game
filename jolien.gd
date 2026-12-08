extends CharacterBody3D

## Enemy AI — chases the player, attacks in melee and takes damage on body parts.
##
## Everything is tunable from the Inspector (no scene edits needed).
## Nodes expected: NavigationAgent3D, AnimationTree, CollisionShape3D,
## and Area3D body parts in the "enemybody" group.

signal died

enum State { IDLE, CHASE, ATTACK, DEAD }

@export_group("Movement")
@export var run_speed := 4.2
@export var acceleration := 12.0
@export var turn_speed := 8.0
@export var gravity := 20.0
@export var separation_radius := 1.6
@export var separation_strength := 1.4

@export_group("Senses")
## Distance at which the enemy notices the player.
@export var detect_range := 45.0
## Once alerted the enemy keeps chasing until the player is this far away.
@export var lose_range := 80.0

@export_group("Combat")
@export var max_health := 6.0
@export var attack_range := 2.5
@export var attack_cooldown := 0.9
@export var knockback_force := 4.0
@export var stagger_time := 0.2

var state: int = State.IDLE
var health := 0.0

var _attack_cd := 0.0
var _stagger := 0.0
var _flash_timer := 0.0
var _nav_ready := false
var _is_alerted := false

var _meshes: Array[MeshInstance3D] = []
var _flash_material: StandardMaterial3D

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var anim_tree: AnimationTree = $AnimationTree
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var player: Node3D


func _ready() -> void:
	add_to_group("enemies")
	health = max_health
	player = _find_player()
	_collect_meshes()
	_make_flash_material()
	_connect_body_parts()

	# Give the NavigationServer a couple of frames to sync the map.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_nav_ready = true


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_set_flash(false)


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

	if state == State.DEAD:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if _attack_cd > 0.0:
		_attack_cd -= delta
	if _stagger > 0.0:
		_stagger -= delta

	if not _nav_ready or player == null or not is_instance_valid(player):
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		move_and_slide()
		return

	var to_player := player.global_position - global_position
	var distance := to_player.length()

	_update_state(distance)

	if _stagger > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		move_and_slide()
		return

	match state:
		State.CHASE:
			nav_agent.target_position = player.global_position
			_move_along_path(delta)
		State.ATTACK:
			_face_direction(to_player, delta)
			velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		_:
			_face_direction(to_player, delta)
			velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

	_update_animation()
	move_and_slide()


# ---------------------------------------------------------------- behaviour

func _update_state(distance: float) -> void:
	if distance <= attack_range:
		state = State.ATTACK
	elif distance <= detect_range or (_is_alerted and distance <= lose_range):
		state = State.CHASE
	else:
		state = State.IDLE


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

	var desired := direction * run_speed + _separation_vector() * separation_strength
	velocity.x = move_toward(velocity.x, desired.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired.z, acceleration * delta)


func _face_direction(direction: Vector3, delta: float) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	# Model forward is -Z, so yaw = atan2(-x, -z).
	var target_yaw := atan2(-flat.x, -flat.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= gravity * delta


## Pushes enemies apart so they do not stack on top of each other.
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


func _update_animation() -> void:
	if anim_tree == null:
		return
	anim_tree.set("parameters/conditions/attack", state == State.ATTACK)
	anim_tree.set("parameters/conditions/run2", state == State.CHASE)


# ---------------------------------------------------------------- combat

## Called by the attack animation (method track).
func _hit_finished() -> void:
	if state == State.DEAD:
		return
	Sfx.play_at("swing", global_position, -5.0, randf_range(0.9, 1.1))
	if _attack_cd > 0.0:
		return
	if player == null or not is_instance_valid(player):
		return
	if global_position.distance_to(player.global_position) > attack_range + 1.0:
		return

	_attack_cd = attack_cooldown
	if player.has_method("_hit"):
		player.call("_hit", global_position.direction_to(player.global_position))


## Used by bullets that hit the character's main collider instead of a bone hitbox.
func take_damage(amount: float) -> void:
	_on_area_3d_body_part_hit(amount)


func _on_area_3d_body_part_hit(dam) -> void:
	if state == State.DEAD:
		return

	_is_alerted = true
	health -= float(dam)
	Sfx.play_at("enemy_hit", global_position, -4.0, randf_range(0.9, 1.15))
	_set_flash(true)
	_flash_timer = 0.12
	_stagger = stagger_time

	if player != null and is_instance_valid(player):
		var away := global_position - player.global_position
		away.y = 0.0
		if away.length_squared() > 0.01:
			velocity += away.normalized() * knockback_force

	if health <= 0.0:
		_die()


func _die() -> void:
	state = State.DEAD
	health = 0.0
	velocity = Vector3.ZERO
	Sfx.play_at("enemy_death", global_position, -3.0, randf_range(0.92, 1.05))
	_set_flash(false)

	# Stop taking hits and stop blocking the player, but keep standing on the floor.
	for node in get_tree().get_nodes_in_group("enemybody"):
		if is_ancestor_of(node):
			node.remove_from_group("enemybody")
			node.set_deferred("monitoring", false)
			node.set_deferred("monitorable", false)
	set_deferred("collision_layer", 0)

	if anim_tree != null:
		anim_tree.set("parameters/conditions/attack", false)
		anim_tree.set("parameters/conditions/run2", false)
		anim_tree.set("parameters/conditions/die", true)

	died.emit()
	await get_tree().create_timer(4.0).timeout
	queue_free()


# ---------------------------------------------------------------- helpers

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


func _collect_meshes() -> void:
	_meshes.clear()
	for child in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(child as MeshInstance3D)


func _make_flash_material() -> void:
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.albedo_color = Color(1.0, 0.15, 0.1, 0.55)


func _set_flash(enabled: bool) -> void:
	for mesh in _meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = _flash_material if enabled else null


## Every body part in the "enemybody" group feeds damage into this enemy.
## (The scene only had the first Area3D wired up, so most hits did nothing.)
func _connect_body_parts() -> void:
	for node in get_tree().get_nodes_in_group("enemybody"):
		if not is_ancestor_of(node):
			continue
		if not node.has_signal("body_part_hit"):
			continue
		if not node.body_part_hit.is_connected(_on_area_3d_body_part_hit):
			node.body_part_hit.connect(_on_area_3d_body_part_hit)
