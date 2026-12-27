class_name MainTable
extends Control

enum Phase {
	IDLE,
	TRUMP_SELECTION,
	PLAYER_TURN,
	AI_TURN,
	TRICK_PAUSE,
	ROUND_OVER,
}

# Match state
var round_number: int = 1
var player_match_wins: int = 0
var ai_match_wins: int = 0
var player_is_dealer: bool = false # Round 1: AI deals, Player calls trump & leads first

# Round state
var phase: Phase = Phase.IDLE
var trump_suit: CardData.Suit = CardData.Suit.SPADES
var trump_chosen: bool = false
var trick_number: int = 0
var player_tricks: int = 0
var ai_tricks: int = 0

var deck_remaining: Array[CardData] = []
var player_hand: Array[CardData] = []
var ai_hand: Array[CardData] = []

var player_stacks: Array[TableStack] = []
var ai_stacks: Array[TableStack] = []

# Current trick state
var current_lead_owner: String = "player" # "player" or "ai"
var led_card: CardData = null
var follow_card: CardData = null

# UI references
var _match_label: Label
var _trump_badge: PanelContainer
var _trump_label: Label
var _trick_label: Label

var _ai_info_label: Label
var _ai_hand_box: HBoxContainer
var _ai_stacks_box: HBoxContainer

var _lead_slot_holder: CenterContainer
var _follow_slot_holder: CenterContainer
var _lead_slot_title: Label
var _follow_slot_title: Label
var _status_label: Label

var _player_stacks_box: HBoxContainer
var _player_hand_box: HBoxContainer
var _player_info_label: Label

var _trump_modal: PanelContainer
var _round_over_modal: PanelContainer
var _round_over_title: Label
var _round_over_body: Label
var _rules_modal: PanelContainer
var _disconnect_modal: PanelContainer
var _next_round_btn: Button

var _rng := RandomNumberGenerator.new()

func _net() -> Node:
	return get_node_or_null("/root/NetworkManager")

func _is_mp() -> bool:
	var net := _net()
	return net != null and net.is_multiplayer

func _is_host() -> bool:
	var net := _net()
	return net != null and net.is_host

func _remote_peer_id() -> int:
	var net := _net()
	return net.remote_peer_id if net != null else 0

func _ready() -> void:
	_rng.randomize()
	_build_table_ui()
	if _is_mp():
		_net().player_left.connect(_on_remote_player_left)
		if _is_host():
			_start_new_round()
		else:
			_status_label.text = "Connected! Waiting for host to deal..."
	else:
		_start_new_round()

func _build_table_ui() -> void:
	# Full screen felt background
	var bg := ColorRect.new()
	bg.color = Color("#114b36")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Subtle inner table border
	var border_panel := Panel.new()
	border_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	border_panel.offset_left = 12
	border_panel.offset_top = 12
	border_panel.offset_right = -12
	border_panel.offset_bottom = -12
	border_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border_style := StyleBoxFlat.new()
	border_style.bg_color = Color(0, 0, 0, 0)
	border_style.border_color = Color("#1e6b4e")
	border_style.set_border_width_all(3)
	border_style.set_corner_radius_all(16)
	border_panel.add_theme_stylebox_override("panel", border_style)
	add_child(border_panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.offset_left = 24
	root_vbox.offset_top = 18
	root_vbox.offset_right = -24
	root_vbox.offset_bottom = -18
	root_vbox.add_theme_constant_override("separation", 8)
	add_child(root_vbox)

	# --- Top HUD Bar ---
	var hud := HBoxContainer.new()
	hud.custom_minimum_size = Vector2(0, 44)
	hud.add_theme_constant_override("separation", 16)
	root_vbox.add_child(hud)

	_match_label = Label.new()
	_match_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_match_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_match_label.add_theme_font_size_override("font_size", 16)
	_match_label.add_theme_color_override("font_color", Color("#ecfdf5"))
	hud.add_child(_match_label)

	_trump_badge = PanelContainer.new()
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("#093022")
	badge_style.border_color = Color("#f59e0b")
	badge_style.set_border_width_all(2)
	badge_style.set_corner_radius_all(10)
	badge_style.content_margin_left = 16
	badge_style.content_margin_right = 16
	badge_style.content_margin_top = 4
	badge_style.content_margin_bottom = 4
	_trump_badge.add_theme_stylebox_override("panel", badge_style)
	hud.add_child(_trump_badge)

	_trump_label = Label.new()
	_trump_label.text = "Trump: Selecting..."
	_trump_label.add_theme_font_size_override("font_size", 16)
	_trump_label.add_theme_color_override("font_color", Color("#fef3c7"))
	_trump_badge.add_child(_trump_label)

	_trick_label = Label.new()
	_trick_label.text = "Trick 0 / 15"
	_trick_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_trick_label.add_theme_font_size_override("font_size", 16)
	_trick_label.add_theme_color_override("font_color", Color("#d1fae5"))
	hud.add_child(_trick_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(spacer)

	var rules_btn := Button.new()
	rules_btn.text = "Rules"
	rules_btn.custom_minimum_size = Vector2(80, 34)
	rules_btn.pressed.connect(func() -> void: _rules_modal.visible = true)
	hud.add_child(rules_btn)

	var new_match_btn := Button.new()
	new_match_btn.text = "New Match"
	new_match_btn.custom_minimum_size = Vector2(105, 34)
	new_match_btn.visible = not _is_mp()
	new_match_btn.pressed.connect(_on_new_match_pressed)
	hud.add_child(new_match_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Leave" if _is_mp() else "Menu"
	menu_btn.custom_minimum_size = Vector2(76, 34)
	menu_btn.pressed.connect(_on_return_to_menu_pressed)
	hud.add_child(menu_btn)

	# --- Opponent Zone ---
	_ai_info_label = Label.new()
	_ai_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ai_info_label.add_theme_font_size_override("font_size", 14)
	_ai_info_label.add_theme_color_override("font_color", Color("#a7f3d0"))
	root_vbox.add_child(_ai_info_label)

	var ai_row := HBoxContainer.new()
	ai_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ai_row.add_theme_constant_override("separation", 28)
	root_vbox.add_child(ai_row)

	_ai_hand_box = HBoxContainer.new()
	_ai_hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_ai_hand_box.add_theme_constant_override("separation", 6)
	ai_row.add_child(_ai_hand_box)

	_ai_stacks_box = HBoxContainer.new()
	_ai_stacks_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_ai_stacks_box.add_theme_constant_override("separation", 10)
	ai_row.add_child(_ai_stacks_box)

	for i in range(5):
		var st := TableStack.new()
		_ai_stacks_box.add_child(st)
		ai_stacks.append(st)

	# --- Center Trick Arena ---
	var arena_center := VBoxContainer.new()
	arena_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena_center.alignment = BoxContainer.ALIGNMENT_CENTER
	arena_center.add_theme_constant_override("separation", 8)
	root_vbox.add_child(arena_center)

	var slots_hbox := HBoxContainer.new()
	slots_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_hbox.add_theme_constant_override("separation", 36)
	arena_center.add_child(slots_hbox)

	var lead_col := _create_trick_slot("LEAD")
	_lead_slot_title = lead_col[0]
	_lead_slot_holder = lead_col[1]
	slots_hbox.add_child(lead_col[2])

	var follow_col := _create_trick_slot("FOLLOW")
	_follow_slot_title = follow_col[0]
	_follow_slot_holder = follow_col[1]
	slots_hbox.add_child(follow_col[2])

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 17)
	_status_label.add_theme_color_override("font_color", Color("#fef08a"))
	arena_center.add_child(_status_label)

	# --- Player Zone ---
	var player_row := HBoxContainer.new()
	player_row.alignment = BoxContainer.ALIGNMENT_CENTER
	player_row.add_theme_constant_override("separation", 28)
	root_vbox.add_child(player_row)

	_player_stacks_box = HBoxContainer.new()
	_player_stacks_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_player_stacks_box.add_theme_constant_override("separation", 10)
	player_row.add_child(_player_stacks_box)

	for i in range(5):
		var st := TableStack.new()
		st.stack_card_clicked.connect(_on_player_stack_clicked)
		_player_stacks_box.add_child(st)
		player_stacks.append(st)

	_player_hand_box = HBoxContainer.new()
	_player_hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_player_hand_box.add_theme_constant_override("separation", 8)
	player_row.add_child(_player_hand_box)

	_player_info_label = Label.new()
	_player_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_player_info_label.add_theme_font_size_override("font_size", 15)
	_player_info_label.add_theme_color_override("font_color", Color("#ffffff"))
	root_vbox.add_child(_player_info_label)

	# --- Overlays ---
	_build_trump_modal()
	_build_round_over_modal()
	_build_rules_modal()

func _create_trick_slot(title_text: String) -> Array:
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)

	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color("#a7f3d0"))
	vbox.add_child(title)

	var slot_panel := PanelContainer.new()
	slot_panel.custom_minimum_size = Vector2(96, 130)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.18)
	style.border_color = Color("#34d399")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	slot_panel.add_theme_stylebox_override("panel", style)
	vbox.add_child(slot_panel)

	var holder := CenterContainer.new()
	slot_panel.add_child(holder)

	return [title, holder, vbox]

func _build_trump_modal() -> void:
	_trump_modal = PanelContainer.new()
	_trump_modal.visible = false
	_trump_modal.set_anchors_preset(Control.PRESET_CENTER)
	_trump_modal.offset_left = -240
	_trump_modal.offset_right = 240
	_trump_modal.offset_top = -150
	_trump_modal.offset_bottom = 50
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0f172a")
	style.border_color = Color("#f59e0b")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	_trump_modal.add_theme_stylebox_override("panel", style)
	add_child(_trump_modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_trump_modal.add_child(vbox)

	var title := Label.new()
	title.text = "You are the Caller (Target: > 8 Tricks)\nChoose the Trump Suit"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#fef3c7"))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "Remember: Heart 7 (#1) and Spade 7 (#2) are always the top two trumps!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(sub)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	for s in [
		CardData.Suit.SPADES,
		CardData.Suit.HEARTS,
		CardData.Suit.DIAMONDS,
		CardData.Suit.CLUBS,
	]:
		var btn := Button.new()
		btn.text = CardData.suit_to_name(s)
		btn.custom_minimum_size = Vector2(100, 44)
		btn.pressed.connect(_on_player_chose_trump.bind(s))
		btn_row.add_child(btn)

func _build_round_over_modal() -> void:
	_round_over_modal = PanelContainer.new()
	_round_over_modal.visible = false
	_round_over_modal.set_anchors_preset(Control.PRESET_CENTER)
	_round_over_modal.offset_left = -220
	_round_over_modal.offset_right = 220
	_round_over_modal.offset_top = -120
	_round_over_modal.offset_bottom = 120
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0f172a")
	style.border_color = Color("#10b981")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	_round_over_modal.add_theme_stylebox_override("panel", style)
	add_child(_round_over_modal)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	_round_over_modal.add_child(vbox)

	_round_over_title = Label.new()
	_round_over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_round_over_title.add_theme_font_size_override("font_size", 22)
	_round_over_title.add_theme_color_override("font_color", Color("#fef08a"))
	vbox.add_child(_round_over_title)

	_round_over_body = Label.new()
	_round_over_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_round_over_body.add_theme_font_size_override("font_size", 15)
	_round_over_body.add_theme_color_override("font_color", Color("#e2e8f0"))
	vbox.add_child(_round_over_body)

	_next_round_btn = Button.new()
	_next_round_btn.text = "Next Round (Swap Dealer)"
	_next_round_btn.custom_minimum_size = Vector2(210, 42)
	_next_round_btn.pressed.connect(_on_next_round_pressed)
	vbox.add_child(_next_round_btn)

	var menu_over_btn := Button.new()
	menu_over_btn.text = "Main Menu"
	menu_over_btn.custom_minimum_size = Vector2(140, 34)
	menu_over_btn.pressed.connect(_on_return_to_menu_pressed)
	vbox.add_child(menu_over_btn)

	_build_disconnect_modal()

func _build_rules_modal() -> void:
	_rules_modal = PanelContainer.new()
	_rules_modal.visible = false
	_rules_modal.set_anchors_preset(Control.PRESET_CENTER)
	_rules_modal.offset_left = -310
	_rules_modal.offset_right = 310
	_rules_modal.offset_top = -220
	_rules_modal.offset_bottom = 220
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0f172a")
	style.border_color = Color("#38bdf8")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	_rules_modal.add_theme_stylebox_override("panel", style)
	add_child(_rules_modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_rules_modal.add_child(vbox)

	var title := Label.new()
	title.text = "Saat-Aath (7-8) — Rules"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#bae6fd"))
	vbox.add_child(title)

	var body := RichTextLabel.new()
	body.fit_content = true
	body.custom_minimum_size = Vector2(540, 300)
	body.text = (
		"• Deck (30 cards): A, K, Q, J, 10, 9, 8 of all 4 suits, plus 7♥ and 7♠.\n\n" +
		"• Deal & Trump: 5 cards are dealt to each hand. The Non-Dealer (Caller) chooses the trump suit. Then 5 face-down and 5 face-up table cards are dealt to each player (15 cards total).\n\n" +
		"• Top Trumps: 7♥ is ALWAYS the highest trump, and 7♠ is ALWAYS the second-highest trump — regardless of which suit is trump! Both 7s count as belonging to the trump suit when following suit.\n\n" +
		"• Play: Non-Dealer leads first. You may play any card from your hand or face-up table stacks. You must follow the suit led if possible. When a face-up table card is played, the face-down card beneath it flips face-up after the trick.\n\n" +
		"• Winning: 15 tricks total. Dealer needs > 7 tricks (8+) to win. Non-Dealer needs > 8 tricks (9+) to win. Exactly 7–8 is a tie!"
	)
	vbox.add_child(body)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(120, 36)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func() -> void: _rules_modal.visible = false)
	vbox.add_child(close_btn)

# --- Game Flow ---

func _on_new_match_pressed() -> void:
	round_number = 1
	player_match_wins = 0
	ai_match_wins = 0
	player_is_dealer = false
	_start_new_round()

func _on_next_round_pressed() -> void:
	if _is_mp():
		if _is_host():
			round_number += 1
			player_is_dealer = not player_is_dealer
			_start_new_round()
		else:
			_next_round_btn.disabled = true
			_next_round_btn.text = "Waiting for Host..."
			_rpc_request_next_round.rpc_id(1)
		return
	round_number += 1
	player_is_dealer = not player_is_dealer
	_start_new_round()

func _start_new_round() -> void:
	phase = Phase.IDLE
	trump_chosen = false
	trick_number = 0
	player_tricks = 0
	ai_tricks = 0
	led_card = null
	follow_card = null
	_clear_arena()
	_round_over_modal.visible = false
	_trump_modal.visible = false
	if _next_round_btn != null:
		_next_round_btn.disabled = false
		_next_round_btn.text = "Next Round (Swap Dealer)"

	deck_remaining = Deck.create_saat_aath_deck()
	Deck.shuffle_cards(deck_remaining, _rng)

	# Deal initial 5 cards each
	player_hand.clear()
	ai_hand.clear()
	for i in range(5):
		player_hand.append(deck_remaining.pop_back())
		ai_hand.append(deck_remaining.pop_back())

	GameRules.sort_hand_cards(player_hand)

	# Clear table stacks until trump is chosen
	for i in range(5):
		player_stacks[i].setup_stack(i, null, null, true)
		ai_stacks[i].setup_stack(i, null, null, false)

	_trump_label.text = "Trump: Choosing..."
	_update_hud()
	_refresh_cards_ui()

	if _is_mp() and _is_host():
		_rpc_sync_initial_deal.rpc_id(
			_remote_peer_id(),
			_serialize_cards(ai_hand),
			not player_is_dealer,
			round_number,
			player_match_wins,
			ai_match_wins
		)

	if not player_is_dealer:
		# Local player is Non-dealer (Caller)
		phase = Phase.TRUMP_SELECTION
		_status_label.text = "Inspect your 5 cards and choose the Trump suit!"
		_trump_modal.visible = true
	else:
		if _is_mp():
			_status_label.text = "Waiting for opponent (Caller) to choose the Trump suit..."
		else:
			# AI is Non-dealer (Caller)
			_status_label.text = "Opponent (Caller) is choosing the Trump suit..."
			await get_tree().create_timer(0.75).timeout
			if not is_inside_tree():
				return
			var ai_trump := AIPlayer.choose_trump(ai_hand)
			_finalize_trump_and_deal_table(ai_trump)

func _on_player_chose_trump(s: CardData.Suit) -> void:
	_trump_modal.visible = false
	if _is_mp() and not _is_host():
		_status_label.text = "Trump selected! Dealing table cards..."
		_rpc_submit_trump_to_server.rpc_id(1, int(s))
		return
	_finalize_trump_and_deal_table(s)

func _finalize_trump_and_deal_table(chosen_suit: CardData.Suit) -> void:
	trump_suit = chosen_suit
	trump_chosen = true
	_trump_label.text = "Trump: %s  (Top: 7H > 7S)" % CardData.suit_to_name(trump_suit)

	var p_ups: Array[CardData] = []
	var a_ups: Array[CardData] = []

	# Deal 5 face-down + 5 face-up cards each
	for i in range(5):
		var p_down: CardData = deck_remaining.pop_back()
		var p_up: CardData = deck_remaining.pop_back()
		player_stacks[i].setup_stack(i, p_down, p_up, true)
		p_ups.append(p_up)

		var a_down: CardData = deck_remaining.pop_back()
		var a_up: CardData = deck_remaining.pop_back()
		ai_stacks[i].setup_stack(i, a_down, a_up, false)
		a_ups.append(a_up)

	GameRules.sort_hand_cards(player_hand, trump_suit, true)

	if _is_mp() and _is_host():
		_rpc_apply_trump_and_table.rpc_id(
			_remote_peer_id(),
			int(trump_suit),
			_serialize_cards(a_ups),
			_serialize_cards(p_ups)
		)

	trick_number = 1
	# Non-dealer leads first trick
	current_lead_owner = "ai" if player_is_dealer else "player"
	_begin_turn()

func _begin_turn() -> void:
	_update_hud()
	var active_turn := current_lead_owner if led_card == null else ("ai" if current_lead_owner == "player" else "player")

	if active_turn == "player":
		phase = Phase.PLAYER_TURN
		if led_card == null:
			_status_label.text = "Trick %d: Your turn to LEAD." % trick_number
		else:
			var eff := led_card.get_effective_suit(trump_suit)
			_status_label.text = "Trick %d: Follow %s if you can." % [
				trick_number,
				CardData.suit_to_name(eff),
			]
		_refresh_cards_ui()
	else:
		phase = Phase.AI_TURN
		_status_label.text = "Trick %d: Waiting for opponent..." % trick_number if _is_mp() else "Trick %d: Opponent is thinking..." % trick_number
		_refresh_cards_ui()
		if not _is_mp():
			await get_tree().create_timer(0.6).timeout
			if not is_inside_tree() or phase != Phase.AI_TURN:
				return
			_execute_ai_turn()

func _execute_ai_turn() -> void:
	var ai_avail := _get_ai_available_cards()
	var ai_table_up: Array[CardData] = []
	for st in ai_stacks:
		var c := st.get_active_card()
		if c != null:
			ai_table_up.append(c)

	var chosen := AIPlayer.choose_card(ai_avail, led_card, trump_suit, ai_table_up)
	_remove_ai_card(chosen)
	_play_card_to_arena(chosen, "ai")

func _on_player_hand_clicked(cv: CardVisual) -> void:
	if phase != Phase.PLAYER_TURN or cv.card_data == null:
		return
	var avail := _get_player_available_cards()
	if not GameRules.is_card_legal(cv.card_data, avail, led_card, trump_suit):
		return
	if _is_mp() and not _is_host():
		phase = Phase.IDLE
		_refresh_cards_ui()
		_rpc_request_play_card.rpc_id(1, int(cv.card_data.suit), int(cv.card_data.rank), "hand", -1)
		return
	var played := cv.card_data
	_remove_player_hand_card(played)
	if _is_mp() and _is_host():
		_rpc_remote_played_card.rpc_id(_remote_peer_id(), int(played.suit), int(played.rank), "hand", -1)
	_play_card_to_arena(played, "player")

func _on_player_stack_clicked(card: CardData, stack_index: int) -> void:
	if phase != Phase.PLAYER_TURN or card == null:
		return
	var avail := _get_player_available_cards()
	if not GameRules.is_card_legal(card, avail, led_card, trump_suit):
		return
	if _is_mp() and not _is_host():
		phase = Phase.IDLE
		_refresh_cards_ui()
		_rpc_request_play_card.rpc_id(1, int(card.suit), int(card.rank), "stack", stack_index)
		return
	player_stacks[stack_index].consume_active_card()
	if _is_mp() and _is_host():
		_rpc_remote_played_card.rpc_id(_remote_peer_id(), int(card.suit), int(card.rank), "stack", stack_index)
	_play_card_to_arena(card, "player")

func _play_card_to_arena(card: CardData, who: String) -> void:
	var cv := CardVisual.new()
	cv.setup(card, true, trump_suit, true)
	cv.set_playable(false, true)
	cv.pivot_offset = CardVisual.CARD_SIZE * 0.5

	var is_lead := (led_card == null)
	var was_cut := (not is_lead and not led_card.is_trump(trump_suit) and card.is_trump(trump_suit))
	var opp_tag := "OPP" if _is_mp() else "AI"

	if is_lead:
		led_card = card
		_clear_container(_lead_slot_holder)
		_lead_slot_holder.add_child(cv)
		_lead_slot_title.text = "LEAD (%s)" % ("YOU" if who == "player" else opp_tag)
		_animate_arena_card_slam(cv, _lead_slot_holder, card, false)
		_begin_turn()
	else:
		follow_card = card
		_clear_container(_follow_slot_holder)
		_follow_slot_holder.add_child(cv)
		_follow_slot_title.text = "FOLLOW (%s)" % ("YOU" if who == "player" else opp_tag)
		_animate_arena_card_slam(cv, _follow_slot_holder, card, was_cut)
		_resolve_current_trick()

func _animate_arena_card_slam(cv: CardVisual, holder: Control, card: CardData, is_cut: bool) -> void:
	cv.scale = Vector2(1.32, 1.32)
	cv.rotation_degrees = randf_range(-5.5, 5.5)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(cv, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(cv, "rotation_degrees", randf_range(-1.5, 1.5), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var center := holder.global_position + holder.size * 0.5
	if card.is_top_trump():
		FXManager.spawn_burst(self, center, Color("#fbbf24"), Color("#fef08a"), 28, 260.0, 0.7)
		FXManager.spawn_callout(self, center - Vector2(0, 35), "TOP TRUMP!", Color("#fde047"), 22)
		_shake_table(5.0)
	elif is_cut:
		FXManager.spawn_burst(self, center, Color("#f97316"), Color("#fde047"), 22, 220.0, 0.6)
		FXManager.spawn_callout(self, center - Vector2(0, 35), "CUT!", Color("#fb923c"), 22)
		_shake_table(3.5)

func _shake_table(intensity: float = 4.0) -> void:
	var orig := position
	var tw := create_tween()
	tw.tween_property(self, "position", orig + Vector2(intensity, -intensity * 0.6), 0.04)
	tw.tween_property(self, "position", orig + Vector2(-intensity * 0.8, intensity * 0.7), 0.04)
	tw.tween_property(self, "position", orig + Vector2(intensity * 0.4, intensity * 0.3), 0.04)
	tw.tween_property(self, "position", orig, 0.04)

func _resolve_current_trick() -> void:
	phase = Phase.TRICK_PAUSE
	_refresh_cards_ui()

	var winner_idx := GameRules.resolve_trick(led_card, follow_card, trump_suit)
	var follower_owner := "ai" if current_lead_owner == "player" else "player"
	var trick_winner := current_lead_owner if winner_idx == 0 else follower_owner

	var win_holder := _lead_slot_holder if winner_idx == 0 else _follow_slot_holder
	var win_pos := win_holder.global_position + win_holder.size * 0.5

	if trick_winner == "player":
		player_tricks += 1
		_status_label.text = "You won Trick %d!" % trick_number
		FXManager.spawn_burst(self, win_pos, Color("#34d399"), Color("#fde047"), 26, 240.0, 0.65)
		FXManager.spawn_callout(self, win_pos - Vector2(0, 25), "+1 TRICK!", Color("#6ee7b7"), 24)
		_pulse_control(_player_info_label)
	else:
		ai_tricks += 1
		_status_label.text = "Opponent won Trick %d." % trick_number
		FXManager.spawn_burst(self, win_pos, Color("#f87171"), Color("#fca5a5"), 18, 190.0, 0.55)
		_pulse_control(_ai_info_label)

	_update_hud()
	await get_tree().create_timer(1.05).timeout
	if not is_inside_tree():
		return

	if _is_mp():
		if _is_host():
			var client_reveals := []
			var host_reveals := []
			for i in range(5):
				if ai_stacks[i].has_unrevealed_bottom():
					ai_stacks[i].reveal_bottom_if_ready()
					var bc := ai_stacks[i].bottom_card
					client_reveals.append([i, int(bc.suit), int(bc.rank)])
				if player_stacks[i].has_unrevealed_bottom():
					player_stacks[i].reveal_bottom_if_ready()
					var hc := player_stacks[i].bottom_card
					host_reveals.append([i, int(hc.suit), int(hc.rank)])
			_rpc_reveal_bottom_cards.rpc_id(_remote_peer_id(), client_reveals, host_reveals)
	else:
		# Reveal any newly uncovered face-down table cards after both cards are played
		for st in player_stacks:
			st.reveal_bottom_if_ready()
		for st in ai_stacks:
			st.reveal_bottom_if_ready()

	_clear_arena()
	led_card = null
	follow_card = null

	if trick_number >= GameRules.TOTAL_TRICKS:
		_finish_round()
	else:
		trick_number += 1
		current_lead_owner = trick_winner
		_begin_turn()

func _pulse_control(ctrl: Control) -> void:
	if ctrl == null:
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2(1.0, 1.0), 0.14)

func _finish_round() -> void:
	phase = Phase.ROUND_OVER
	_refresh_cards_ui()

	var dealer_tricks := player_tricks if player_is_dealer else ai_tricks
	var non_dealer_tricks := ai_tricks if player_is_dealer else player_tricks
	var outcome := GameRules.determine_round_outcome(dealer_tricks, non_dealer_tricks)

	var player_target := GameRules.DEALER_TARGET if player_is_dealer else GameRules.NON_DEALER_TARGET
	var ai_target := GameRules.NON_DEALER_TARGET if player_is_dealer else GameRules.DEALER_TARGET
	var player_won_round := false

	match outcome:
		GameRules.RoundOutcome.DEALER_WIN:
			if player_is_dealer:
				player_match_wins += 1
				player_won_round = true
				_round_over_title.text = "You Win the Round!"
			else:
				ai_match_wins += 1
				_round_over_title.text = "Opponent Wins the Round!"
		GameRules.RoundOutcome.NON_DEALER_WIN:
			if not player_is_dealer:
				player_match_wins += 1
				player_won_round = true
				_round_over_title.text = "You Win the Round!"
			else:
				ai_match_wins += 1
				_round_over_title.text = "Opponent Wins the Round!"
		GameRules.RoundOutcome.TIE:
			_round_over_title.text = "Tie Round (7–8)!"

	if player_won_round:
		FXManager.spawn_confetti(self, size * 0.5)

	_round_over_body.text = (
		"You (%s): %d tricks (Target: > %d)\n" +
		"Opponent (%s): %d tricks (Target: > %d)\n\n" +
		"Match Score — You: %d  |  Opponent: %d"
	) % [
		"Dealer" if player_is_dealer else "Caller",
		player_tricks,
		player_target,
		"Caller" if player_is_dealer else "Dealer",
		ai_tricks,
		ai_target,
		player_match_wins,
		ai_match_wins,
	]

	_update_hud()
	_round_over_modal.visible = true

# --- Helpers ---

func _get_player_available_cards() -> Array[CardData]:
	var avail: Array[CardData] = []
	for c in player_hand:
		avail.append(c)
	for st in player_stacks:
		var c := st.get_active_card()
		if c != null:
			avail.append(c)
	return avail

func _get_ai_available_cards() -> Array[CardData]:
	var avail: Array[CardData] = []
	for c in ai_hand:
		avail.append(c)
	for st in ai_stacks:
		var c := st.get_active_card()
		if c != null:
			avail.append(c)
	return avail

func _remove_player_hand_card(target: CardData) -> void:
	for i in range(player_hand.size()):
		if player_hand[i].equals(target):
			player_hand.remove_at(i)
			return

func _remove_ai_card(target: CardData) -> void:
	for i in range(ai_hand.size()):
		if ai_hand[i].equals(target):
			ai_hand.remove_at(i)
			return
	for st in ai_stacks:
		var c := st.get_active_card()
		if c != null and c.equals(target):
			st.consume_active_card()
			return

func _update_hud() -> void:
	_match_label.text = "Round %d   |   Match: You %d – %d AI" % [
		round_number, player_match_wins, ai_match_wins
	]
	_trick_label.text = "Trick %d / %d" % [trick_number, GameRules.TOTAL_TRICKS]

	var p_role := "Dealer (Target > 7)" if player_is_dealer else "Caller (Target > 8)"
	var a_role := "Caller (Target > 8)" if player_is_dealer else "Dealer (Target > 7)"
	_player_info_label.text = "YOU — %s   |   Tricks Won: %d" % [p_role, player_tricks]
	_ai_info_label.text = "OPPONENT — %s   |   Tricks Won: %d" % [a_role, ai_tricks]

func _refresh_cards_ui() -> void:
	# Rebuild AI hand (face down)
	_clear_container(_ai_hand_box)
	for c in ai_hand:
		var cv := CardVisual.new()
		cv.setup(c, false)
		cv.set_playable(false, false)
		_ai_hand_box.add_child(cv)

	# Update AI stacks
	var empty_legal: Array[CardData] = []
	for st in ai_stacks:
		st.update_visuals(trump_suit, trump_chosen, false, empty_legal)

	# Compute legal moves for player if it's their turn
	var is_player_turn := (phase == Phase.PLAYER_TURN)
	var legal_moves: Array[CardData] = []
	if is_player_turn:
		legal_moves = GameRules.get_legal_moves(_get_player_available_cards(), led_card, trump_suit)

	# Rebuild Player hand
	_clear_container(_player_hand_box)
	for c in player_hand:
		var cv := CardVisual.new()
		cv.setup(c, true, trump_suit, trump_chosen)
		var legal := false
		for l in legal_moves:
			if l.equals(c):
				legal = true
				break
		cv.set_playable(is_player_turn, legal)
		cv.card_clicked.connect(_on_player_hand_clicked)
		_player_hand_box.add_child(cv)

	# Update Player stacks
	for st in player_stacks:
		st.update_visuals(trump_suit, trump_chosen, is_player_turn, legal_moves)

func _clear_arena() -> void:
	_clear_container(_lead_slot_holder)
	_clear_container(_follow_slot_holder)
	_lead_slot_title.text = "LEAD"
	_follow_slot_title.text = "FOLLOW"

func _clear_container(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()

func _on_return_to_menu_pressed() -> void:
	var net := _net()
	if net != null:
		net.leave_game()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_remote_player_left(_peer_id: int) -> void:
	phase = Phase.IDLE
	_trump_modal.visible = false
	_round_over_modal.visible = false
	if _disconnect_modal != null:
		_disconnect_modal.visible = true

func _build_disconnect_modal() -> void:
	_disconnect_modal = PanelContainer.new()
	_disconnect_modal.visible = false
	_disconnect_modal.set_anchors_preset(Control.PRESET_CENTER)
	_disconnect_modal.offset_left = -200
	_disconnect_modal.offset_right = 200
	_disconnect_modal.offset_top = -90
	_disconnect_modal.offset_bottom = 90
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0f172a")
	style.border_color = Color("#f87171")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	_disconnect_modal.add_theme_stylebox_override("panel", style)
	add_child(_disconnect_modal)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	_disconnect_modal.add_child(vbox)

	var lbl := Label.new()
	lbl.text = "Opponent Disconnected"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color("#fecaca"))
	vbox.add_child(lbl)

	var btn := Button.new()
	btn.text = "Return to Main Menu"
	btn.custom_minimum_size = Vector2(180, 38)
	btn.pressed.connect(_on_return_to_menu_pressed)
	vbox.add_child(btn)

# --- Multiplayer RPCs & Serialization ---

func _serialize_cards(cards: Array[CardData]) -> Array:
	var arr := []
	for c in cards:
		arr.append([int(c.suit), int(c.rank)])
	return arr

func _deserialize_cards(arr: Array) -> Array[CardData]:
	var res: Array[CardData] = []
	for item in arr:
		res.append(CardData.new(int(item[0]) as CardData.Suit, int(item[1]) as CardData.Rank))
	return res

@rpc("authority", "reliable")
func _rpc_sync_initial_deal(
	my_hand_arr: Array,
	am_i_dealer: bool,
	p_round: int,
	opp_wins: int,
	my_wins: int
) -> void:
	phase = Phase.IDLE
	trump_chosen = false
	trick_number = 0
	player_tricks = 0
	ai_tricks = 0
	led_card = null
	follow_card = null
	_clear_arena()
	_round_over_modal.visible = false
	_trump_modal.visible = false
	if _next_round_btn != null:
		_next_round_btn.disabled = false
		_next_round_btn.text = "Next Round (Swap Dealer)"

	round_number = p_round
	player_is_dealer = am_i_dealer
	player_match_wins = my_wins
	ai_match_wins = opp_wins

	player_hand = _deserialize_cards(my_hand_arr)
	GameRules.sort_hand_cards(player_hand)

	ai_hand.clear()
	for i in range(5):
		ai_hand.append(CardData.new(CardData.Suit.SPADES, CardData.Rank.ACE))
		player_stacks[i].setup_stack(i, null, null, true)
		ai_stacks[i].setup_stack(i, null, null, false)

	_trump_label.text = "Trump: Choosing..."
	_update_hud()
	_refresh_cards_ui()

	if not player_is_dealer:
		phase = Phase.TRUMP_SELECTION
		_status_label.text = "Inspect your 5 cards and choose the Trump suit!"
		_trump_modal.visible = true
	else:
		_status_label.text = "Waiting for opponent (Caller) to choose the Trump suit..."

@rpc("any_peer", "reliable")
func _rpc_submit_trump_to_server(suit_int: int) -> void:
	if not _is_host() or not player_is_dealer or trump_chosen:
		return
	_finalize_trump_and_deal_table(suit_int as CardData.Suit)

@rpc("authority", "reliable")
func _rpc_apply_trump_and_table(suit_int: int, my_up_arr: Array, opp_up_arr: Array) -> void:
	trump_suit = suit_int as CardData.Suit
	trump_chosen = true
	_trump_label.text = "Trump: %s  (Top: 7H > 7S)" % CardData.suit_to_name(trump_suit)

	var my_ups := _deserialize_cards(my_up_arr)
	var opp_ups := _deserialize_cards(opp_up_arr)
	for i in range(5):
		# Use placeholder hidden bottom cards until revealed by Host
		player_stacks[i].setup_stack(i, CardData.new(CardData.Suit.SPADES, CardData.Rank.SEVEN), my_ups[i], true)
		ai_stacks[i].setup_stack(i, CardData.new(CardData.Suit.SPADES, CardData.Rank.SEVEN), opp_ups[i], false)

	GameRules.sort_hand_cards(player_hand, trump_suit, true)
	trick_number = 1
	current_lead_owner = "ai" if player_is_dealer else "player"
	_begin_turn()

@rpc("any_peer", "reliable")
func _rpc_request_play_card(suit_int: int, rank_int: int, source_type: String, stack_index: int) -> void:
	if not _is_host() or phase != Phase.AI_TURN:
		return
	var card := CardData.new(suit_int as CardData.Suit, rank_int as CardData.Rank)
	var avail := _get_ai_available_cards()
	if not GameRules.is_card_legal(card, avail, led_card, trump_suit):
		return
	if source_type == "hand":
		_remove_ai_card(card)
	elif source_type == "stack" and stack_index >= 0 and stack_index < 5:
		ai_stacks[stack_index].consume_active_card()
	else:
		return
	_rpc_confirm_client_play.rpc_id(_remote_peer_id(), suit_int, rank_int, source_type, stack_index)
	_play_card_to_arena(card, "ai")

@rpc("authority", "reliable")
func _rpc_confirm_client_play(suit_int: int, rank_int: int, source_type: String, stack_index: int) -> void:
	var card := CardData.new(suit_int as CardData.Suit, rank_int as CardData.Rank)
	if source_type == "hand":
		_remove_player_hand_card(card)
	elif source_type == "stack" and stack_index >= 0 and stack_index < 5:
		player_stacks[stack_index].consume_active_card()
	_play_card_to_arena(card, "player")

@rpc("authority", "reliable")
func _rpc_remote_played_card(suit_int: int, rank_int: int, source_type: String, stack_index: int) -> void:
	var card := CardData.new(suit_int as CardData.Suit, rank_int as CardData.Rank)
	if source_type == "hand":
		if not ai_hand.is_empty():
			ai_hand.pop_back()
	elif source_type == "stack" and stack_index >= 0 and stack_index < 5:
		ai_stacks[stack_index].consume_active_card()
	_play_card_to_arena(card, "ai")

@rpc("authority", "reliable")
func _rpc_reveal_bottom_cards(my_reveals: Array, opp_reveals: Array) -> void:
	for item in my_reveals:
		var idx := int(item[0])
		var card := CardData.new(int(item[1]) as CardData.Suit, int(item[2]) as CardData.Rank)
		player_stacks[idx].bottom_card = card
		player_stacks[idx].reveal_bottom_if_ready()
	for item in opp_reveals:
		var idx := int(item[0])
		var card := CardData.new(int(item[1]) as CardData.Suit, int(item[2]) as CardData.Rank)
		ai_stacks[idx].bottom_card = card
		ai_stacks[idx].reveal_bottom_if_ready()

@rpc("any_peer", "reliable")
func _rpc_request_next_round() -> void:
	if _is_host() and phase == Phase.ROUND_OVER:
		round_number += 1
		player_is_dealer = not player_is_dealer
		_start_new_round()
