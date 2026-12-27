class_name FXManager
extends RefCounted

## Spawns a one-shot CPUParticles2D burst (WebGL2-safe) at `global_pos` inside `parent`.
static func spawn_burst(
	parent: Node,
	pos: Vector2,
	color_primary: Color = Color("#fbbf24"),
	color_secondary: Color = Color("#fef08a"),
	amount: int = 24,
	spread_speed: float = 220.0,
	lifetime: float = 0.65
) -> void:
	if parent == null or not parent.is_inside_tree():
		return

	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = lifetime
	p.spread = 180.0
	p.direction = Vector2(0, -1)
	p.gravity = Vector2(0, 320)
	p.initial_velocity_min = spread_speed * 0.45
	p.initial_velocity_max = spread_speed
	p.angular_velocity_min = -240.0
	p.angular_velocity_max = 240.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0

	var grad := Gradient.new()
	grad.set_color(0, color_primary)
	grad.add_point(0.5, color_secondary)
	grad.set_color(grad.get_point_count() - 1, Color(color_secondary.r, color_secondary.g, color_secondary.b, 0.0))
	p.color_ramp = grad

	parent.add_child(p)

	# Auto-cleanup after particle lifetime
	var timer := parent.get_tree().create_timer(lifetime + 0.3)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)

## Spawns a celebratory confetti fountain across the top/center for round wins.
static func spawn_confetti(parent: Node, center_pos: Vector2) -> void:
	var colors := [
		Color("#fbbf24"),
		Color("#34d399"),
		Color("#f87171"),
		Color("#60a5fa"),
		Color("#f472b6"),
	]
	for i in range(colors.size()):
		var offset := Vector2((i - 2) * 110.0, -40.0)
		spawn_burst(
			parent,
			center_pos + offset,
			colors[i],
			Color("#ffffff"),
			28,
			340.0,
			1.25
		)

## Spawns a Balatro-style floating callout label ("TOP TRUMP!", "+1 TRICK!", "CUT!")
static func spawn_callout(
	parent: Control,
	pos: Vector2,
	text: String,
	color: Color = Color("#fde047"),
	font_size: int = 24
) -> void:
	if parent == null or not parent.is_inside_tree():
		return

	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#091e16"))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.position = pos - Vector2(120, 20)
	lbl.custom_minimum_size = Vector2(240, 40)
	lbl.pivot_offset = Vector2(120, 20)
	lbl.scale = Vector2(0.4, 0.4)
	lbl.rotation_degrees = randf_range(-6.0, 6.0)
	parent.add_child(lbl)

	var tw := parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2(1.15, 1.15), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(lbl, "scale", Vector2(1.0, 1.0), 0.10)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(0.45)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(lbl):
			lbl.queue_free()
	)
