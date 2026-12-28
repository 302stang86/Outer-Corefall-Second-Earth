extends "res://scripts/tw_gun_pose.gd"
# Closes the right hand round a bat, knife, axe or baton, whatever clip is playing, and puts the left hand on a two-handed one.
# The weapon itself still hangs from the player's hand bone (scripts/player.gd); this only seats it in the palm and bends the fingers.

var held: Node3D                      # the bone attachment that carries the weapon
var both := false
var swinging := false
const FIST := {"Thumb": [22, 34, 38], "": [62, 84, 52]}
const SECOND := 0.27                  # metres up the handle for the left hand

func _process_modification_with_delta(_delta: float) -> void:
	if _sk == null or held == null or not is_instance_valid(held) or held.get_child_count() == 0:
		return
	_fingers("R", FIST, 1.0)
	var item := held.get_child(0) as Node3D
	var h := _hand("R")
	var rest := _rest("Hand_R")
	# the handle runs along the thumb direction through the middle of the closed fist
	var up: Vector3 = h["t"]
	var out_: Vector3 = h["d"]
	var turn := Basis(up.cross(out_).normalized(), up, out_)       # cutting edge toward the knuckles
	var at: Vector3 = (h["d"] as Vector3) * (float(h["reach"]) * 0.86) + (h["n"] as Vector3) * 0.024
	item.transform = Transform3D(rest.basis.inverse() * turn, rest.basis.inverse() * at)
	if not both or swinging:
		return
	# two-handed: carried across the front of the body, head up on the left
	var D := _turn("Chest")
	var c := _pose("Chest").origin
	var along := (D * Vector3(0.76, 0.58, 0.28)).normalized()
	var base := c + D * Vector3(-0.115, -0.150, 0.175) * _H
	_grip("R", base, along, D * Vector3(0.35, -0.25, 1.0), D * Vector3(-0.8, -1.0, -0.4))
	_grip("L", base + along * SECOND, along, D * Vector3(-0.45, 0.10, 1.0), D * Vector3(0.8, -1.0, 0.0))
	_fingers("L", FIST, 1.0)

# Puts a closed fist at a point of the handle, thumb toward the head of the tool.
func _grip(side: String, spot: Vector3, along: Vector3, reach_dir: Vector3, pole: Vector3) -> void:
	var h := _hand(side)
	var d := (reach_dir - along * reach_dir.dot(along)).normalized()
	var turn := Basis(d, along, d.cross(along)) * Basis(h["d"], h["t"], (h["d"] as Vector3).cross(h["t"])).inverse()
	_arm(side, spot - turn * ((h["d"] as Vector3) * (float(h["reach"]) * 0.86) + (h["n"] as Vector3) * 0.024), turn, pole)
