class_name MainMenu
extends Control

const NetworkMgr := preload("res://scripts/core/network_manager.gd")

var _fan_cards: Array[CardVisual] = []
var _fan_base_pos: Array[Vector2] = []
var _fan_base_rot: Array[float] = []
var _time_elapsed: float = 0.0

var _rules_modal: PanelContainer
var _lobby_modal: PanelContainer
var _web_quit_note: Label

var _host_relay_input: LineEdit
var _host_pass_input: LineEdit
var _host_room_output: LineEdit
var _host_invite_output: LineEdit
var _host_status_label: Label
var _host_start_btn: Button
var _host_stop_btn: Button

var _join_relay_input: LineEdit
var _join_link_input: LineEdit
var _join_pass_input: LineEdit
var _join_status_label: Label

func _net() -> Node:
	return get_node_or_null("/root/NetworkManager")

func _ready() -> void:
	_build_menu_ui()
	_spawn_ambient_particles()
	_connect_network_signals()

func _process(delta: float) -> void:
	_time_elapsed += delta
	for i in range(_fan_cards.size()):
		var cv := _fan_cards[i]
		if is_instance_valid(cv):
			var phase := float(i) * 0.85
			cv.position.y = _fan_base_pos[i].y + sin(_time_elapsed * 2.1 + phase) * 6.0
			cv.rotation_degrees = _fan_base_rot[i] + cos(_time_elapsed * 1.6 + phase) * 1.8

func _build_menu_ui() -> void:
	# Rich emerald felt background
	var bg := ColorRect.new()
	bg.color = Color("#0c3828")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Outer ornate brass frame
	var outer_frame := Panel.new()
	outer_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_frame.offset_left = 18
	outer_frame.offset_top = 18
	outer_frame.offset_right = -18
	outer_frame.offset_bottom = -18
	outer_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outer_style := StyleBoxFlat.new()
	outer_style.bg_color = Color(0, 0, 0, 0)
	outer_style.border_color = Color("#ca8a04")
	outer_style.set_border_width_all(3)
	outer_style.set_corner_radius_all(18)
	outer_frame.add_theme_stylebox_override("panel", outer_style)
	add_child(outer_frame)

	# Inner subtle emerald frame
	var inner_frame := Panel.new()
	inner_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner_frame.offset_left = 28
	inner_frame.offset_top = 28
	inner_frame.offset_right = -28
	inner_frame.offset_bottom = -28
	inner_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner_style := StyleBoxFlat.new()
	inner_style.bg_color = Color(0, 0, 0, 0)
	inner_style.border_color = Color("#1e6b4e")
	inner_style.set_border_width_all(2)
	inner_style.set_corner_radius_all(12)
	inner_frame.add_theme_stylebox_override("panel", inner_style)
	add_child(inner_frame)

	# Center Layout
	var center_vbox := VBoxContainer.new()
	center_vbox.set_anchors_preset(Control.PRESET_CENTER)
	center_vbox.offset_left = -320
	center_vbox.offset_right = 320
	center_vbox.offset_top = -320
	center_vbox.offset_bottom = 320
	center_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center_vbox.add_theme_constant_override("separation", 14)
	add_child(center_vbox)

	# Title
	var title_lbl := Label.new()
	title_lbl.text = "SAAT-AATH"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 58)
	title_lbl.add_theme_color_override("font_color", Color("#fef08a"))
	title_lbl.add_theme_color_override("font_outline_color", Color("#451a03"))
	title_lbl.add_theme_constant_override("outline_size", 8)
	center_vbox.add_child(title_lbl)

	# Crimson & Gold "7 - 8" badge
	var badge_panel := PanelContainer.new()
	badge_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("#7f1d1d")
	badge_style.border_color = Color("#f59e0b")
	badge_style.set_border_width_all(2)
	badge_style.set_corner_radius_all(10)
	badge_style.content_margin_left = 22
	badge_style.content_margin_right = 22
	badge_style.content_margin_top = 4
	badge_style.content_margin_bottom = 4
	badge_panel.add_theme_stylebox_override("panel", badge_style)
	center_vbox.add_child(badge_panel)

	var badge_lbl := Label.new()
	badge_lbl.text = "7 - 8"
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 24)
	badge_lbl.add_theme_color_override("font_color", Color("#fde68a"))
	badge_panel.add_child(badge_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "The Classic Indian Trick-Taking Card Game"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 16)
	sub_lbl.add_theme_color_override("font_color", Color("#a7f3d0"))
	center_vbox.add_child(sub_lbl)

	# Hero Card Fan (A♠, 7♥, 7♠, K♥ — inspired by cover art)
	var fan_stage := Control.new()
	fan_stage.custom_minimum_size = Vector2(420, 155)
	fan_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fan_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vbox.add_child(fan_stage)

	var hero_cards: Array[CardData] = [
		CardData.new(CardData.Suit.SPADES, CardData.Rank.ACE),
		CardData.new(CardData.Suit.HEARTS, CardData.Rank.SEVEN),
		CardData.new(CardData.Suit.SPADES, CardData.Rank.SEVEN),
		CardData.new(CardData.Suit.HEARTS, CardData.Rank.KING),
	]
	var positions := [
		Vector2(56, 22),
		Vector2(132, 10),
		Vector2(208, 10),
		Vector2(284, 22),
	]
	var rotations := [-12.0, -4.0, 4.0, 12.0]

	for i in range(hero_cards.size()):
		var cv := CardVisual.new()
		cv.setup(hero_cards[i], true, CardData.Suit.SPADES, true)
		cv.set_playable(false, true)
		cv.position = positions[i]
		cv.pivot_offset = CardVisual.CARD_SIZE * 0.5
		cv.rotation_degrees = rotations[i]
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fan_stage.add_child(cv)
		_fan_cards.append(cv)
		_fan_base_pos.append(positions[i])
		_fan_base_rot.append(rotations[i])

	# Menu Buttons
	var btn_box := VBoxContainer.new()
	btn_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_box.add_theme_constant_override("separation", 12)
	center_vbox.add_child(btn_box)

	var new_game_btn := _create_menu_button("New Game", Color("#b45309"), Color("#f59e0b"), Color("#fffbeb"))
	new_game_btn.pressed.connect(_on_new_game_pressed)
	btn_box.add_child(new_game_btn)

	var online_btn := _create_menu_button("2 Player (Online)", Color("#1d4ed8"), Color("#60a5fa"), Color("#eff6ff"))
	online_btn.pressed.connect(_on_online_pressed)
	btn_box.add_child(online_btn)

	var how_to_btn := _create_menu_button("How to Play?", Color("#065f46"), Color("#34d399"), Color("#ecfdf5"))
	how_to_btn.pressed.connect(func() -> void: _rules_modal.visible = true)
	btn_box.add_child(how_to_btn)

	var quit_btn := _create_menu_button("Quit", Color("#7f1d1d"), Color("#f87171"), Color("#fef2f2"))
	quit_btn.pressed.connect(_on_quit_pressed)
	btn_box.add_child(quit_btn)

	_web_quit_note = Label.new()
	_web_quit_note.text = "Close the browser tab to exit the Web version."
	_web_quit_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_web_quit_note.visible = false
	_web_quit_note.add_theme_font_size_override("font_size", 13)
	_web_quit_note.add_theme_color_override("font_color", Color("#fde68a"))
	center_vbox.add_child(_web_quit_note)

	_build_rules_modal()
	_build_lobby_modal()

func _create_menu_button(label_text: String, bg_col: Color, border_col: Color, text_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(240, 48)
	btn.pivot_offset = Vector2(120, 24)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_col
	normal.border_color = border_col
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	normal.shadow_color = Color(0, 0, 0, 0.35)
	normal.shadow_size = 5
	normal.shadow_offset = Vector2(0, 3)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.15)
	hover.border_color = Color("#fef08a")

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg_col.darkened(0.15)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)

	btn.mouse_entered.connect(func() -> void:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "rotation_degrees", randf_range(-1.5, 1.5), 0.1)
	)
	btn.mouse_exited.connect(func() -> void:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)
		tw.tween_property(btn, "rotation_degrees", 0.0, 0.1)
	)
	return btn

func _spawn_ambient_particles() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(640, 380)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(620, 360)
	p.amount = 28
	p.lifetime = 4.5
	p.gravity = Vector2(0, -12)
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 16.0
	p.spread = 180.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	p.color = Color(0.98, 0.85, 0.35, 0.25)
	add_child(p)
	move_child(p, 1)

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
	style.border_color = Color("#f59e0b")
	style.set_border_width_all(3)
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
	title.text = "How to Play Saat-Aath (7-8)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#fef08a"))
	vbox.add_child(title)

	var body := RichTextLabel.new()
	body.fit_content = true
	body.custom_minimum_size = Vector2(540, 300)
	body.text = (
		"- Deck (30 cards): A, K, Q, J, 10, 9, 8 of all 4 suits, plus Heart 7 and Spade 7.\n\n" +
		"- Deal & Trump: 5 cards are dealt to each hand. The Non-Dealer (Caller) chooses the trump suit. Then 5 face-down and 5 face-up table cards are dealt to each player (15 cards total).\n\n" +
		"- Top Trumps: Heart 7 (#1) is ALWAYS the highest trump, and Spade 7 (#2) is ALWAYS the second-highest trump, regardless of which suit is trump! Both 7s count as belonging to the trump suit when following suit.\n\n" +
		"- Play: Non-Dealer leads first. Play any card from your hand or face-up table stacks, following the suit led if possible. When a face-up table card is played, the face-down card beneath it flips face-up after the trick.\n\n" +
		"- Winning: 15 tricks total. Dealer needs > 7 tricks (8+) to win. Non-Dealer needs > 8 tricks (9+) to win. Exactly 7-8 is a tie!"
	)
	vbox.add_child(body)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(120, 36)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func() -> void: _rules_modal.visible = false)
	vbox.add_child(close_btn)

func _on_new_game_pressed() -> void:
	var net := _net()
	if net != null:
		net.leave_game()
	get_tree().change_scene_to_file("res://scenes/main_table.tscn")

func _on_online_pressed() -> void:
	_lobby_modal.visible = true

func _on_quit_pressed() -> void:
	if OS.has_feature("web"):
		_web_quit_note.visible = true
	else:
		get_tree().quit()

func _connect_network_signals() -> void:
	var net := _net()
	if net != null:
		net.lobby_status_changed.connect(_on_lobby_status_changed)
		net.relay_room_created.connect(_on_relay_room_created)
		net.connection_failed_msg.connect(_on_connection_failed_msg)
		net.match_ready.connect(_on_match_ready)

	var params := NetworkMgr.get_url_join_params()
	if not params.is_empty():
		if params.has("room_code") and _join_link_input != null:
			_join_link_input.text = str(params["room_code"])
			if params.has("relay_url") and _join_relay_input != null:
				_join_relay_input.text = str(params["relay_url"])
			_lobby_modal.visible = true
		elif params.has("direct_url") and _join_link_input != null:
			_join_link_input.text = str(params["direct_url"])
			_lobby_modal.visible = true

func _build_lobby_modal() -> void:
	_lobby_modal = PanelContainer.new()
	_lobby_modal.visible = false
	_lobby_modal.set_anchors_preset(Control.PRESET_CENTER)
	_lobby_modal.offset_left = -320
	_lobby_modal.offset_right = 320
	_lobby_modal.offset_top = -255
	_lobby_modal.offset_bottom = 255
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0f172a")
	style.border_color = Color("#60a5fa")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	_lobby_modal.add_theme_stylebox_override("panel", style)
	add_child(_lobby_modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_lobby_modal.add_child(vbox)

	var title := Label.new()
	title.text = "2 Player Online (Host & Join in Browser or Desktop)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color("#bfdbfe"))
	vbox.add_child(title)

	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(580, 370)
	vbox.add_child(tabs)

	# --- Tab 1: Host Game ---
	var host_tab := VBoxContainer.new()
	host_tab.name = "Host Game"
	host_tab.add_theme_constant_override("separation", 8)
	tabs.add_child(host_tab)

	var host_info := Label.new()
	host_info.text = "Create a private 2-player room via the Relay (works directly inside itch.io!)."
	host_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host_info.add_theme_font_size_override("font_size", 13)
	host_info.add_theme_color_override("font_color", Color("#cbd5e1"))
	host_tab.add_child(host_info)

	var relay_lbl := Label.new()
	relay_lbl.text = "Relay Server URL:"
	host_tab.add_child(relay_lbl)

	_host_relay_input = LineEdit.new()
	_host_relay_input.text = NetworkMgr.DEFAULT_RELAY_URL
	_host_relay_input.placeholder_text = "wss://your-relay.onrender.com or ws://localhost:8910"
	host_tab.add_child(_host_relay_input)

	var pass_row := HBoxContainer.new()
	pass_row.add_theme_constant_override("separation", 10)
	host_tab.add_child(pass_row)

	var hpass_lbl := Label.new()
	hpass_lbl.text = "Room Password:"
	pass_row.add_child(hpass_lbl)

	_host_pass_input = LineEdit.new()
	_host_pass_input.text = _generate_room_code()
	_host_pass_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pass_row.add_child(_host_pass_input)

	var host_btns := HBoxContainer.new()
	host_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	host_btns.add_theme_constant_override("separation", 12)
	host_tab.add_child(host_btns)

	_host_start_btn = Button.new()
	_host_start_btn.text = "Create Room & Host"
	_host_start_btn.custom_minimum_size = Vector2(180, 38)
	_host_start_btn.pressed.connect(_on_host_start_pressed)
	host_btns.add_child(_host_start_btn)

	_host_stop_btn = Button.new()
	_host_stop_btn.text = "Leave Room"
	_host_stop_btn.custom_minimum_size = Vector2(140, 38)
	_host_stop_btn.visible = false
	_host_stop_btn.pressed.connect(_on_host_stop_pressed)
	host_btns.add_child(_host_stop_btn)

	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 8)
	host_tab.add_child(code_row)

	var code_lbl := Label.new()
	code_lbl.text = "Room Code:"
	code_row.add_child(code_lbl)

	_host_room_output = LineEdit.new()
	_host_room_output.editable = false
	_host_room_output.placeholder_text = "(created after clicking Host)"
	_host_room_output.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_row.add_child(_host_room_output)

	var inv_row := HBoxContainer.new()
	inv_row.add_theme_constant_override("separation", 8)
	host_tab.add_child(inv_row)

	_host_invite_output = LineEdit.new()
	_host_invite_output.editable = false
	_host_invite_output.placeholder_text = "Invite link will appear here..."
	_host_invite_output.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_row.add_child(_host_invite_output)

	var copy_btn := Button.new()
	copy_btn.text = "Copy Link"
	copy_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_host_invite_output.text)
		_host_status_label.text = "Invite link copied to clipboard!"
	)
	inv_row.add_child(copy_btn)

	_host_status_label = Label.new()
	_host_status_label.text = ""
	_host_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_host_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_host_status_label.add_theme_color_override("font_color", Color("#6ee7b7"))
	host_tab.add_child(_host_status_label)

	# --- Tab 2: Join Game ---
	var join_tab := VBoxContainer.new()
	join_tab.name = "Join Game"
	join_tab.add_theme_constant_override("separation", 8)
	tabs.add_child(join_tab)

	var join_info := Label.new()
	join_info.text = "Enter the host's Room Code (or paste Invite Link) and Password:"
	join_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	join_info.add_theme_font_size_override("font_size", 13)
	join_info.add_theme_color_override("font_color", Color("#cbd5e1"))
	join_tab.add_child(join_info)

	var link_lbl := Label.new()
	link_lbl.text = "Room Code or Invite Link:"
	join_tab.add_child(link_lbl)

	_join_link_input = LineEdit.new()
	_join_link_input.placeholder_text = "e.g. K7P9M2 or https://...?room=K7P9M2"
	join_tab.add_child(_join_link_input)

	var jpass_lbl := Label.new()
	jpass_lbl.text = "Room Password:"
	join_tab.add_child(jpass_lbl)

	_join_pass_input = LineEdit.new()
	_join_pass_input.placeholder_text = "Enter room password"
	join_tab.add_child(_join_pass_input)

	var jrelay_lbl := Label.new()
	jrelay_lbl.text = "Relay Server URL:"
	join_tab.add_child(jrelay_lbl)

	_join_relay_input = LineEdit.new()
	_join_relay_input.text = NetworkMgr.DEFAULT_RELAY_URL
	join_tab.add_child(_join_relay_input)

	var join_btn := Button.new()
	join_btn.text = "Join Room"
	join_btn.custom_minimum_size = Vector2(180, 40)
	join_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	join_btn.pressed.connect(_on_join_submit)
	join_tab.add_child(join_btn)

	_join_status_label = Label.new()
	_join_status_label.text = ""
	_join_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_join_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_join_status_label.add_theme_color_override("font_color", Color("#fde047"))
	join_tab.add_child(_join_status_label)

	var close_btn := Button.new()
	close_btn.text = "Cancel / Back"
	close_btn.custom_minimum_size = Vector2(140, 34)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func() -> void:
		var net := _net()
		if net != null:
			net.leave_game()
		_host_start_btn.visible = true
		_host_stop_btn.visible = false
		_lobby_modal.visible = false
	)
	vbox.add_child(close_btn)

func _generate_room_code() -> String:
	var chars := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var code := ""
	for i in range(6):
		code += chars[randi() % chars.length()]
	return code

func _on_host_start_pressed() -> void:
	var relay_url := _host_relay_input.text.strip_edges()
	var pass_str := _host_pass_input.text.strip_edges()
	if pass_str.is_empty():
		_host_status_label.text = "Please enter a room password."
		return
	var net := _net()
	if net == null:
		return
	var err: int = net.host_via_relay(relay_url, pass_str)
	if err == OK:
		_host_start_btn.visible = false
		_host_stop_btn.visible = true

func _on_host_stop_pressed() -> void:
	var net := _net()
	if net != null:
		net.leave_game()
	_host_start_btn.visible = true
	_host_stop_btn.visible = false
	_host_room_output.text = ""
	_host_invite_output.text = ""
	_host_status_label.text = "Left room."

func _on_relay_room_created(code: String, invite_link: String) -> void:
	if _host_room_output != null:
		_host_room_output.text = code
	if _host_invite_output != null:
		_host_invite_output.text = invite_link

func _on_join_submit() -> void:
	var code_or_link := _join_link_input.text.strip_edges()
	var pass_str := _join_pass_input.text.strip_edges()
	var relay_url := _join_relay_input.text.strip_edges()
	var net := _net()
	if net == null:
		return
	# If user pasted a direct ws://host:port without room=, connect directly; otherwise use Relay
	if (code_or_link.begins_with("ws://") or code_or_link.begins_with("wss://")) and not ("room=" in code_or_link):
		net.join_game(code_or_link, pass_str)
	else:
		net.join_via_relay(relay_url, code_or_link, pass_str)

func _on_lobby_status_changed(text: String) -> void:
	if _host_status_label != null:
		_host_status_label.text = text
	if _join_status_label != null:
		_join_status_label.text = text

func _on_connection_failed_msg(reason: String) -> void:
	if _host_status_label != null:
		_host_status_label.text = reason
	if _join_status_label != null:
		_join_status_label.text = reason

func _on_match_ready() -> void:
	get_tree().change_scene_to_file("res://scenes/main_table.tscn")
