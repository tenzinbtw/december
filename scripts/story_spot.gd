class_name StorySpot
extends Node3D
## A spot in the world you can interact with that plays a dialogue block, e.g.
## the beach chair Joshpyn sleeps on. Hidden from the [E] prompt until its
## `needs` flags match (same as needs: in the dialogue file).

@export var prompt := "Sleep"
@export var block := "sleep_chair"
## e.g. "tenturong_left, !slept". Empty = always usable.
@export var needs := ""


func _ready() -> void:
	add_to_group("interactable")


func _process(_delta: float) -> void:
	visible = DialogueScript.needs_met(DialogueScript.split_flags(needs), GameState.flags)


func interact(_player: Node3D) -> void:
	var game := get_tree().current_scene
	if game.busy:
		return
	await game.play_block(block)
