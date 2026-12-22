class_name PadUI
extends RefCounted
# Controller helpers: makes menu buttons and sliders reachable with the d-pad and A button.

static func prepare(root: Node) -> void:
	if root == null or not GameSettings.pad_mode:
		return
	var first: Control = null
	for c in root.find_children("*", "Control", true, false):
		if c is BaseButton or c is HSlider:
			c.focus_mode = Control.FOCUS_ALL
			if c is BaseButton:
				c.add_theme_stylebox_override("focus", c.get_theme_stylebox("hover"))
			if first == null and c.is_visible_in_tree() and not (c is BaseButton and c.disabled):
				first = c
	if first != null:
		first.grab_focus()

# True when the node under focus is gone or hidden, so the page needs a fresh focus.
static func lost_focus(root: Node) -> bool:
	var f := root.get_viewport().gui_get_focus_owner() if root.is_inside_tree() else null
	return f == null or not f.is_visible_in_tree()
