class_name NPC
extends Node3D
## A character you can walk up to and talk to. Which dialogue block plays is
## picked from the dialogue file by `talk:` = npc_id and the flags.

@export var npc_id := "tenturong"
@export var display_name := "Tenturong"
@export var prompt := "Talk"
## What they do when nobody is talking to them, and what they face while doing it.
@export var rest_anim := "idle"
@export var rest_facing: NodePath
## What they do while being talked to, and whether they turn round for it
## (someone sitting on a ledge or holding a fishing rod stays put).
@export var talk_anim := "idle"
@export var turn_to_talk := true

@onready var model: CharacterModel = $Model


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("npc")


func interact(player: Node3D) -> void:
	get_tree().current_scene.talk_to(self, player)


func face_towards(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0
	if d.length() > 0.01:
		var t := create_tween()
		t.tween_property(model, "rotation:y", atan2(d.x, d.z) - rotation.y, 0.25)


## Back to their own business (e.g. Tenturong warming his hands at the fire).
func rest() -> void:
	var t := get_node_or_null(rest_facing) as Node3D
	if t:
		face_towards(t.global_position)
	model.play_anim(rest_anim)


## Turn to someone who wants to talk.
func attend(who: Node3D) -> void:
	if turn_to_talk:
		face_towards(who.global_position)
	model.play_anim(talk_anim)


## Gone from the scene (walked off). They stay gone if the area is reloaded
## while their `gone_flag` is on (see beach_area.gd).
func vanish() -> void:
	hide()
	remove_from_group("interactable")
	remove_from_group("npc")
	for b in find_children("*", "CollisionObject3D", true, false):
		b.process_mode = Node.PROCESS_MODE_DISABLED
