class_name TableStack
extends Control

signal stack_card_clicked(card_data: CardData, stack_index: int)

const STACK_SIZE := Vector2(92, 130)

var stack_index: int = 0
var bottom_card: CardData = null
var top_card: CardData = null
var bottom_revealed: bool = false
var is_player_owner: bool = true

var _bottom_visual: CardVisual
var _top_visual: CardVisual

func _init() -> void:
	custom_minimum_size = STACK_SIZE
	size = STACK_SIZE

func _ready() -> void:
	_bottom_visual = CardVisual.new()
	_bottom_visual.position = Vector2(0, 6)
	add_child(_bottom_visual)

	_top_visual = CardVisual.new()
	_top_visual.position = Vector2(4, 0)
	add_child(_top_visual)

	_bottom_visual.card_clicked.connect(_on_visual_clicked)
	_top_visual.card_clicked.connect(_on_visual_clicked)
	_refresh()

func setup_stack(p_index: int, p_bottom: CardData, p_top: CardData, p_is_player: bool) -> void:
	stack_index = p_index
	bottom_card = p_bottom
	top_card = p_top
	bottom_revealed = false
	is_player_owner = p_is_player
	if is_inside_tree():
		_refresh()

func get_active_card() -> CardData:
	if top_card != null:
		return top_card
	if bottom_card != null and bottom_revealed:
		return bottom_card
	return null

func has_unrevealed_bottom() -> bool:
	return top_card == null and bottom_card != null and not bottom_revealed

func consume_active_card() -> CardData:
	if top_card != null:
		var played := top_card
		top_card = null
		_refresh()
		return played
	if bottom_card != null and bottom_revealed:
		var played := bottom_card
		bottom_card = null
		_refresh()
		return played
	return null

func reveal_bottom_if_ready() -> void:
	if top_card == null and bottom_card != null and not bottom_revealed:
		bottom_revealed = true
		_refresh()
		if _bottom_visual != null:
			_bottom_visual.play_flip_reveal()

func update_visuals(
	trump_suit: CardData.Suit,
	show_trump: bool,
	can_interact: bool,
	legal_cards: Array[CardData]
) -> void:
	if not is_inside_tree():
		return
	_refresh()
	var active := get_active_card()
	if active == null:
		return
	var legal := false
	for c in legal_cards:
		if c.equals(active):
			legal = true
			break
	if top_card != null:
		_top_visual.setup(top_card, true, trump_suit, show_trump)
		_top_visual.set_playable(can_interact, legal)
	elif bottom_card != null and bottom_revealed:
		_bottom_visual.setup(bottom_card, true, trump_suit, show_trump)
		_bottom_visual.set_playable(can_interact, legal)

func _on_visual_clicked(cv: CardVisual) -> void:
	if cv.card_data != null:
		stack_card_clicked.emit(cv.card_data, stack_index)

func _refresh() -> void:
	if _bottom_visual == null or _top_visual == null:
		return
	if bottom_card != null:
		_bottom_visual.visible = true
		_bottom_visual.setup(bottom_card, bottom_revealed, CardData.Suit.SPADES, false)
		if not bottom_revealed:
			_bottom_visual.set_playable(false, false)
	else:
		_bottom_visual.visible = false

	if top_card != null:
		_top_visual.visible = true
	else:
		_top_visual.visible = false
