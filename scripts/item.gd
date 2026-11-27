class_name PickupItem
extends Node3D
## Something lying on the beach you can pick up. Picking it up plays its
## dialogue block (which sets the flags that change other conversations).

@export var item_name := "Phone"
@export var pickup_block := "pickup_phone"
@export var prompt := "Pick up"
## Shown in the inventory (I).
@export_multiline var description := ""
@export var icon: Texture2D
## How to stand the model up for the close-up when it's picked up (degrees).
@export var showcase_rotation := Vector3(90, 0, 0)

var _t := 0.0
@onready var sparkle: Node3D = $Sparkle


func _ready() -> void:
	add_to_group("interactable")
	PS1Materials.apply(self)


func _process(delta: float) -> void:
	_t += delta
	# a pixel glint that blinks on and off so the item is findable in the dark
	sparkle.visible = fmod(_t, 1.6) < 0.35 or fmod(_t + 0.2, 1.6) < 0.12
	sparkle.rotation.z = floor(_t * 4.0) * PI / 4.0


func interact(player: Node3D) -> void:
	get_tree().current_scene.pick_up(self, player)
