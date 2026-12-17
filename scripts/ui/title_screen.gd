class_name TitleScreen
extends CanvasLayer
## Title over the live camp at golden hour: Play solo, and the online room buttons (co-op arrives
## in M2). The first button press also enables audio (browser autoplay policy).

signal play_solo
signal new_camp

var has_save := false
var _root: Control
var _new_button: Button
var _confirm := false


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.theme = UiKit.theme()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shade := ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	float k = smoothstep(0.15, 0.75, 1.0 - abs(UV.x - 0.5) * 2.0);
	COLOR = vec4(0.06, 0.04, 0.05, 0.62 * k);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	shade.material = m
	_root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	_root.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var title := UiKit.label("Lantern Lake", 34, Color(1.0, 0.86, 0.6))
	title.add_theme_constant_override("outline_size", 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := UiKit.label("a cosy camp by the lake, for one or two", 11, UiKit.INK_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	box.add_child(gap)

	var solo := _button(box, "Continue" if has_save else "Start a new camp")
	solo.pressed.connect(_on_solo)
	if has_save:
		_new_button = _button(box, "New camp")
		_new_button.pressed.connect(_on_new)
	var guide_b := _button(box, "Field guide")
	guide_b.pressed.connect(_on_guide)
	var host := _button(box, "Create a room")
	host.disabled = true
	host.tooltip_text = "Online co-op arrives in the next milestone"
	var join := _button(box, "Join a room")
	join.disabled = true
	var soon := UiKit.label("online rooms: coming soon", 9, UiKit.INK_DIM)
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(soon)
	var keys := UiKit.label("WASD / arrows to walk  ·  E or Space to use", 9, UiKit.INK_DIM)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(keys)
	solo.grab_focus.call_deferred()


func _button(parent: Control, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_entered.connect(func(): AudioService.play("ui_tick", -12.0))
	parent.add_child(b)
	return b


var _guide: GuidePanel


func _on_guide() -> void:
	AudioService.enable()
	if _guide == null:
		_guide = GuidePanel.new()
		_root.add_child(_guide)
	_guide.open(null)


func _on_new() -> void:
	AudioService.enable()
	if not _confirm:
		_confirm = true
		_new_button.text = "Start over? Press again"
		AudioService.play("ui_tick", -6.0)
		return
	new_camp.emit()


func _on_solo() -> void:
	AudioService.enable()
	AudioService.play("ui_tick", -6.0)
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.8)
	tw.tween_callback(queue_free)
	play_solo.emit()
