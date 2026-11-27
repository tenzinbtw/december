class_name BeachBall
extends RigidBody3D
## The beach ball: bounces, rolls on the sand, floats in the shallows.
## Joshpyn kicks it by walking into it (player.gd _kick_things).

const RADIUS := 0.22
const SEA_Y := -0.35

var _home := Vector3.ZERO
var _bonk_cool := 0.0


func setup(_mesh: MeshInstance3D) -> void:
	add_to_group("kickable")
	mass = 0.25
	collision_layer = 4                 # its own layer: the camera doesn't bump into it
	collision_mask = 1 | 2 | 8          # ground and rocks, people and the fire, invisible walls
	continuous_cd = true
	linear_damp = 0.15
	angular_damp = 0.5
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.55
	pm.friction = 0.6
	physics_material_override = pm
	var c := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = RADIUS
	c.shape = sh
	add_child(c)
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_bump)
	_home = global_position


func _physics_process(delta: float) -> void:
	_bonk_cool = maxf(0.0, _bonk_cool - delta)
	# float: the deeper under the surface, the harder the water pushes up
	var depth := SEA_Y + 0.05 - (global_position.y - RADIUS * 0.3)
	if depth > 0.0:
		var k := clampf(depth / RADIUS, 0.0, 1.0)
		apply_central_force(Vector3.UP * mass * 9.8 * 1.9 * k)
		linear_velocity *= 1.0 - 1.5 * delta   # water drag
	# lost it somehow? put it back
	if global_position.y < -6.0:
		global_position = _home
		linear_velocity = Vector3.ZERO


func _on_bump(_b: Node) -> void:
	if _bonk_cool <= 0.0 and linear_velocity.length() > 1.5:
		Sound.play("ball_bounce", 0.1, -6.0)
		_bonk_cool = 0.2
