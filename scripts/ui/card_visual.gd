class_name CardVisual
extends Control

signal card_clicked(card_visual: CardVisual)

const CARD_SIZE := Vector2(86, 120)

var card_data: CardData = null
var face_up: bool = true
var interactable: bool = false
var is_legal: bool = true
var trump_suit: CardData.Suit = CardData.Suit.SPADES
var show_trump_badge: bool = false

var _hovered: bool = false
var _panel: Panel
var _top_left_label: Label
var _bottom_right_label: Label
var _center_label: Label
var _badge_label: Label
var _back_pattern: ColorRect
var _back_inner: Panel

func _init() -> void:
	custom_minimum_size = CARD_SIZE
	size = CARD_SIZE
	mouse_default_cursor_shape = Control.CURSOR_ARROW

func _ready() -> void:
	_build_ui()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_refresh()

func setup(
	p_card: CardData,
	p_face_up: bool = true,
	p_trump_suit: CardData.Suit = CardData.Suit.SPADES,
	p_show_trump_badge: bool = false
) -> void:
	card_data = p_card
	face_up = p_face_up
	trump_suit = p_trump_suit
	show_trump_badge = p_show_trump_badge
	if is_inside_tree():
		_refresh()

func set_playable(p_interactable: bool, p_is_legal: bool = true) -> void:
	interactable = p_interactable
	is_legal = p_is_legal
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (interactable and is_legal) else Control.CURSOR_ARROW
	if is_inside_tree():
		_refresh()

func _gui_input(event: InputEvent) -> void:
	if not interactable or not is_legal or not face_up:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			card_clicked.emit(self)
			accept_event()

func _on_mouse_entered() -> void:
	_hovered = true
	if interactable and is_legal and face_up:
		var tw := create_tween()
		tw.tween_property(_panel, "position:y", -10.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_mouse_exited() -> void:
	_hovered = false
	var tw := create_tween()
	tw.tween_property(_panel, "position:y", 0.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _build_ui() -> void:
	_panel = Panel.new()
	_panel.size = CARD_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	# Card back elements
	_back_inner = Panel.new()
	_back_inner.position = Vector2(6, 6)
	_back_inner.size = CARD_SIZE - Vector2(12, 12)
	_back_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back_style := StyleBoxFlat.new()
	back_style.bg_color = Color("#1e3a8a")
	back_style.border_color = Color("#93c5fd")
	back_style.set_border_width_all(2)
	back_style.set_corner_radius_all(6)
	_back_inner.add_theme_stylebox_override("panel", back_style)
	_panel.add_child(_back_inner)

	var back_emblem := Label.new()
	back_emblem.text = "7·8"
	back_emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back_emblem.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	back_emblem.size = _back_inner.size
	back_emblem.add_theme_font_size_override("font_size", 20)
	back_emblem.add_theme_color_override("font_color", Color("#bfdbfe"))
	back_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_inner.add_child(back_emblem)

	# Card face elements
	_top_left_label = Label.new()
	_top_left_label.position = Vector2(7, 4)
	_top_left_label.size = Vector2(40, 36)
	_top_left_label.add_theme_font_size_override("font_size", 15)
	_top_left_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_top_left_label)

	_bottom_right_label = Label.new()
	_bottom_right_label.position = Vector2(CARD_SIZE.x - 47, CARD_SIZE.y - 40)
	_bottom_right_label.size = Vector2(40, 36)
	_bottom_right_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bottom_right_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_bottom_right_label.add_theme_font_size_override("font_size", 15)
	_bottom_right_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_bottom_right_label)

	_center_label = Label.new()
	_center_label.position = Vector2(0, 26)
	_center_label.size = Vector2(CARD_SIZE.x, 68)
	_center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center_label.add_theme_font_size_override("font_size", 36)
	_center_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_center_label)

	_badge_label = Label.new()
	_badge_label.position = Vector2(CARD_SIZE.x - 30, 5)
	_badge_label.size = Vector2(24, 18)
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_badge_label.add_theme_font_size_override("font_size", 11)
	_badge_label.add_theme_color_override("font_color", Color("#b45309"))
	_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_badge_label)

func _refresh() -> void:
	if _panel == null:
		return

	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(8)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 2)

	if not face_up or card_data == null:
		style.bg_color = Color("#f8fafc")
		style.border_color = Color("#cbd5e1")
		style.set_border_width_all(2)
		_panel.add_theme_stylebox_override("panel", style)
		_back_inner.visible = true
		_top_left_label.visible = false
		_bottom_right_label.visible = false
		_center_label.visible = false
		_badge_label.visible = false
		modulate = Color(1, 1, 1, 1)
		return

	_back_inner.visible = false
	_top_left_label.visible = true
	_bottom_right_label.visible = true
	_center_label.visible = true

	var is_tr := show_trump_badge and card_data.is_trump(trump_suit)
	var is_top := card_data.is_top_trump()

	if is_top:
		style.bg_color = Color("#fffbeb")
	elif is_tr:
		style.bg_color = Color("#fefce8")
	else:
		style.bg_color = Color("#ffffff")

	if interactable and is_legal:
		style.border_color = Color("#f59e0b")
		style.set_border_width_all(3)
		modulate = Color(1, 1, 1, 1)
	elif interactable and not is_legal:
		style.border_color = Color("#94a3b8")
		style.set_border_width_all(1)
		modulate = Color(0.62, 0.65, 0.68, 0.9)
	else:
		style.border_color = Color("#cbd5e1")
		style.set_border_width_all(2)
		modulate = Color(1, 1, 1, 1)

	_panel.add_theme_stylebox_override("panel", style)

	var col := Color("#dc2626") if card_data.is_red() else Color("#0f172a")
	var rank_str := card_data.get_rank_label()
	var suit_str := card_data.get_suit_symbol()

	_top_left_label.text = "%s\n%s" % [rank_str, suit_str]
	_top_left_label.add_theme_color_override("font_color", col)

	_bottom_right_label.text = "%s\n%s" % [suit_str, rank_str]
	_bottom_right_label.add_theme_color_override("font_color", col)

	_center_label.text = suit_str
	_center_label.add_theme_color_override("font_color", col)

	if is_top:
		_badge_label.visible = true
		_badge_label.text = "★" if card_data.suit == CardData.Suit.HEARTS else "☆"
	elif is_tr:
		_badge_label.visible = true
		_badge_label.text = "T"
	else:
		_badge_label.visible = false
