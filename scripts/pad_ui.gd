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
				c.add_theme_stylebox_override("focus", c.get_theme_stylebox("pressed"))     # gold border marks the selection
			if first == null and c.is_visible_in_tree() and not (c is BaseButton and c.disabled):
				first = c
	if first != null:
		first.grab_focus()

# True when the node under focus is gone or hidden, so the page needs a fresh focus.
static func lost_focus(root: Node) -> bool:
	var f := root.get_viewport().gui_get_focus_owner() if root.is_inside_tree() else null
	return f == null or not f.is_visible_in_tree()

# Every control on a page that the controller can land on, in top to bottom order.
static func focusables(root: Node) -> Array:
	var out: Array = []
	for c in root.find_children("*", "Control", true, false):
		if (c is BaseButton or c is HSlider) and c.is_visible_in_tree() and not (c is BaseButton and c.disabled):
			c.focus_mode = Control.FOCUS_ALL
			out.append(c)
	return out

static func move(root: Node, d: int) -> void:
	var list := focusables(root)
	if list.is_empty():
		return
	var cur: Control = root.get_viewport().gui_get_focus_owner()
	var i := list.find(cur)
	(list[posmod(i + d, list.size()) if i >= 0 else 0] as Control).grab_focus()

static func adjust(root: Node, d: int) -> void:
	var cur: Control = root.get_viewport().gui_get_focus_owner()
	if cur is HSlider:
		cur.value += d * max(cur.step, (cur.max_value - cur.min_value) / 20.0)

static func activate(root: Node) -> void:
	var cur: Control = root.get_viewport().gui_get_focus_owner()
	if cur == null or not root.is_ancestor_of(cur):
		prepare(root)
		return
	if cur is CheckButton or cur is CheckBox:
		cur.button_pressed = not cur.button_pressed
	elif cur is BaseButton and not cur.disabled:
		cur.pressed.emit()
