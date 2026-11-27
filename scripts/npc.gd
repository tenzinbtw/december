class_name NPC
extends Node3D
## A character you can walk up to and talk to. Which dialogue block plays is
## picked from the dialogue file by `talk:` = npc_id and the flags.

@export var npc_id := "tenturong"
@export var display_name := "Tenturong"
@export var prompt := "Talk"

@onready var model: CharacterModel = $Model


func _ready() -> void:
	add_to_group("interactable")


func interact(player: Node3D) -> void:
	get_tree().current_scene.talk_to(self, player)


func face_towards(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0
	if d.length() > 0.01:
		var t := create_tween()
		t.tween_property(model, "rotation:y", atan2(d.x, d.z) - rotation.y, 0.25)
