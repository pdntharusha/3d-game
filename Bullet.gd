extends Node3D


const SPEED = 40
const DAMAGE = 1


@onready var mesh = $MeshInstance3D
@onready var ray = $RayCast3D
@onready var particles = $GPUParticles3D


func _ready():
	pass


func _process(delta):
	position += transform.basis * Vector3(0, 0, -SPEED) * delta
	if ray.is_colliding():
		mesh.visible = false
		particles.emitting = true
		ray.enabled = false
		Sfx.play_at("impact", global_position, -6.0, randf_range(0.9, 1.1))
		_damage(ray.get_collider())
		await get_tree().create_timer(1.0).timeout
		queue_free()


func _damage(collider) -> void:
	if collider == null:
		return

	# Body-part hitbox (Area3D in the "enemybody" group).
	if collider.is_in_group("enemybody") and collider.has_method("hit"):
		collider.hit()
		return

	# The character's main capsule can be hit before the bone hitboxes,
	# so fall back to the enemy root and damage it directly.
	var node = collider
	while node != null:
		if node.is_in_group("enemies") and node.has_method("take_damage"):
			node.take_damage(DAMAGE)
			return
		node = node.get_parent()


func _on_timer_timeout():
	queue_free()
	
