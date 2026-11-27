@tool
class_name FogWall
extends Node3D
## A wall of drifting fog you can't walk through: the line between two areas.
## Move/rotate it in the editor; it faces along its local Z (walk "into" it from -Z).
## Later a gap or a trigger in the fog can lead on to the next area.

const SHADER := preload("res://shaders/fog_wall.gdshader")

@export var width := 40.0
@export var height := 3.2
## how many mist cards, one behind another, and how far apart
@export var layers := 5
@export var spacing := 1.4
## where the invisible wall sits (which card it's behind)
@export var block_after_layer := 1
@export var fog_color := Color(0.55, 0.6, 0.76)
## no fog where world Z is below this (keeps side walls from hanging out past a cliff edge)
@export var clip_min_z := -100000.0


func _ready() -> void:
	for c in get_children():
		c.queue_free()
	for i in layers:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(width + i * 2.0, height)
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("fog_color", fog_color)
		m.set_shader_parameter("seed", float(i) * 1.7)
		m.set_shader_parameter("density", 0.45 + 0.4 * float(i) / max(1, layers - 1))
		m.set_shader_parameter("min_z", clip_min_z)
		m.set_shader_parameter("speed", 0.03 + 0.015 * (i % 2))
		m.render_priority = layers - i   # nearest card drawn last
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(0, height * 0.5 - 0.4, i * spacing)
		add_child(mi)
	if Engine.is_editor_hint():
		return
	var body := StaticBody3D.new()
	body.collision_layer = 8   # invisible-wall layer: the camera ignores it
	body.collision_mask = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(width + 4.0, 12.0, 0.6)
	c.shape = b
	c.position = Vector3(0, 5.0, block_after_layer * spacing)
	body.add_child(c)
	add_child(body)
