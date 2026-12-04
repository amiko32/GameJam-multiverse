extends Node3D

const Art = preload("res://scripts/art.gd")

var direction := Vector3.FORWARD
var damage := 0.0
var speed := 0.0
var lifetime := 3.0
var bounces := 0
var bounced := false
var friendly := false
var charged := false
var tint := Color.WHITE

func setup(at: Vector3, heading: Vector3, amount: float, pace: float, is_friendly: bool, color: Color, rebounds: int) -> void:
	position = at
	direction = heading.normalized()
	damage = amount
	speed = pace
	friendly = is_friendly
	tint = color
	bounces = rebounds
	var glow := Art.material(color, 1.35)
	var radius := 0.12 if friendly else 0.17
	Art.orb(self, Vector3.ZERO, radius, glow, 8)
	Art.crystal(self, Vector3(0, 0, 0.14), radius * 0.68, 0.50, glow, 4).rotation.x = PI / 2.0
	_align()

func advance(delta: float, game: Node3D) -> bool:
	lifetime -= delta
	if lifetime <= 0.0:
		return false
	var from := global_position
	var to := from + direction * speed * delta
	var mask := 13 if friendly else 3
	var ray := PhysicsRayQueryParameters3D.create(from, to, mask)
	ray.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if friendly and game.hit_trial_relay(from, hit.get("position", to), charged):
		return false
	if hit.is_empty():
		global_position = to
		return true
	var collider: CollisionObject3D = hit.collider
	var at: Vector3 = hit.position
	if friendly and (collider.collision_layer & 4) != 0:
		game.hurt_enemy(collider, damage, "ricochet" if bounced else "bolt")
	elif not friendly and collider == game.mage:
		game.hurt_mage(damage)
	elif bounces > 0 and collider.collision_layer == 1 and hit.normal != Vector3.ZERO:
		direction = direction.bounce(hit.normal).normalized()
		global_position = at + direction * 0.028
		bounces -= 1
		if not bounced:
			damage *= 1.60
		bounced = true
		_align()
		game.spark(at, tint, 0.42)
		return true
	game.spark(at, tint, 0.36)
	return false

func _align() -> void:
	basis = Basis.looking_at(direction)
