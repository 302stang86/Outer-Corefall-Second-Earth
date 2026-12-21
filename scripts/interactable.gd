class_name Interactable
extends Node3D
# Something the player can look at and press E on (wreck items, doors, signs).

var prompt := "Interact"
var on_interact: Callable
var used := false
var one_shot := true

func _ready() -> void:
	add_to_group("interactable")

func get_prompt() -> String:
	return prompt

func interact(player: Player) -> void:
	if used and one_shot:
		return
	used = true
	if on_interact.is_valid():
		on_interact.call(player)
	if one_shot:
		visible = false
		remove_from_group("interactable")
