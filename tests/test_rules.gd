extends SceneTree

var _failures: int = 0

func _init() -> void:
	print("=== Running Saat-Aath (7-8) Headless Tests ===")
	_test_deck_composition()
	_test_seven_effective_suit_and_ranking()
	_test_follow_suit_rules()
	_test_trick_resolution()
	_test_quotas_and_tie()
	_test_full_15_trick_simulation()
	_test_main_scene_instantiation()
	_test_network_link_parsing()

	if _failures == 0:
		print("ALL TESTS PASSED!")
		quit(0)
	else:
		printerr("TESTS FAILED: %d failure(s)" % _failures)
		quit(1)

func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: %s" % msg)

func _assert_eq(a, b, msg: String) -> void:
	if a != b:
		_failures += 1
		printerr("FAIL: %s (expected %s, got %s)" % [msg, str(b), str(a)])

func _test_deck_composition() -> void:
	var deck := Deck.create_saat_aath_deck()
	_assert_eq(deck.size(), 30, "Deck must have 30 cards")

	var seen := {}
	for c in deck:
		_assert_true(int(c.rank) >= 7, "No card below 7 allowed: %s" % c.get_display_name())
		if c.rank == CardData.Rank.SEVEN:
			_assert_true(
				c.suit == CardData.Suit.HEARTS or c.suit == CardData.Suit.SPADES,
				"Only 7♥ and 7♠ allowed, got %s" % c.get_display_name()
			)
		seen[c.get_display_name()] = true

	_assert_eq(seen.size(), 30, "All 30 cards must be unique")

func _test_seven_effective_suit_and_ranking() -> void:
	var seven_h := CardData.new(CardData.Suit.HEARTS, CardData.Rank.SEVEN)
	var seven_s := CardData.new(CardData.Suit.SPADES, CardData.Rank.SEVEN)
	var ace_c := CardData.new(CardData.Suit.CLUBS, CardData.Rank.ACE)
	var ace_s := CardData.new(CardData.Suit.SPADES, CardData.Rank.ACE)

	# When Clubs are trump:
	var trump := CardData.Suit.CLUBS
	_assert_eq(seven_h.get_effective_suit(trump), CardData.Suit.CLUBS, "7♥ effective suit is Clubs when Clubs is trump")
	_assert_eq(seven_s.get_effective_suit(trump), CardData.Suit.CLUBS, "7♠ effective suit is Clubs when Clubs is trump")
	_assert_true(seven_h.get_trump_power(trump) > seven_s.get_trump_power(trump), "7♥ > 7♠")
	_assert_true(seven_s.get_trump_power(trump) > ace_c.get_trump_power(trump), "7♠ > A♣")
	_assert_eq(ace_s.is_trump(trump), false, "A♠ is not trump when Clubs is trump")

func _test_follow_suit_rules() -> void:
	var trump := CardData.Suit.CLUBS
	var seven_s := CardData.new(CardData.Suit.SPADES, CardData.Rank.SEVEN)
	var king_d := CardData.new(CardData.Suit.DIAMONDS, CardData.Rank.KING)
	var eight_c := CardData.new(CardData.Suit.CLUBS, CardData.Rank.EIGHT)
	var ace_s := CardData.new(CardData.Suit.SPADES, CardData.Rank.ACE)

	# Case 1: Opponent leads A♠. Player holds 7♠ and K♦ (no regular spades).
	# 7♠ is a trump, NOT a spade! So player is void in spades and may play either 7♠ or K♦.
	var avail1: Array[CardData] = [seven_s, king_d]
	var legal1 := GameRules.get_legal_moves(avail1, ace_s, trump)
	_assert_eq(legal1.size(), 2, "7♠ does not count as Spade when Clubs is trump; player can play 7♠ or K♦")

	# Case 2: Opponent leads 8♣ (trump). Player holds 7♠ and K♦.
	# Player MUST play 7♠ because 7♠ belongs to the trump suit!
	var legal2 := GameRules.get_legal_moves(avail1, eight_c, trump)
	_assert_eq(legal2.size(), 1, "Must follow trump lead with 7♠")
	_assert_true(legal2[0].equals(seven_s), "Only legal card is 7♠")

	# Case 3: Opponent leads 7♠. Player holds 8♣ and K♦.
	# Since 7♠ is trump, player must follow with 8♣!
	var avail2: Array[CardData] = [eight_c, king_d]
	var legal3 := GameRules.get_legal_moves(avail2, seven_s, trump)
	_assert_eq(legal3.size(), 1, "Must follow 7♠ lead with trump 8♣")
	_assert_true(legal3[0].equals(eight_c), "Only legal card is 8♣")

func _test_trick_resolution() -> void:
	var trump := CardData.Suit.DIAMONDS
	var seven_h := CardData.new(CardData.Suit.HEARTS, CardData.Rank.SEVEN)
	var seven_s := CardData.new(CardData.Suit.SPADES, CardData.Rank.SEVEN)
	var ace_d := CardData.new(CardData.Suit.DIAMONDS, CardData.Rank.ACE)
	var king_h := CardData.new(CardData.Suit.HEARTS, CardData.Rank.KING)
	var ace_c := CardData.new(CardData.Suit.CLUBS, CardData.Rank.ACE)
	var eight_h := CardData.new(CardData.Suit.HEARTS, CardData.Rank.EIGHT)

	# 7♥ beats 7♠
	_assert_eq(GameRules.resolve_trick(seven_s, seven_h, trump), 1, "7♥ beats 7♠")
	# 7♠ beats A♦ (trump ace)
	_assert_eq(GameRules.resolve_trick(ace_d, seven_s, trump), 1, "7♠ beats A♦")
	# Off-suit non-trump loses to lead even if higher rank
	_assert_eq(GameRules.resolve_trick(eight_h, ace_c, trump), 0, "8♥ lead beats A♣ off-suit slough")
	# Same non-trump suit higher rank wins
	_assert_eq(GameRules.resolve_trick(eight_h, king_h, trump), 1, "K♥ beats 8♥")

func _test_quotas_and_tie() -> void:
	_assert_eq(GameRules.determine_round_outcome(8, 7), GameRules.RoundOutcome.DEALER_WIN, "Dealer 8 wins")
	_assert_eq(GameRules.determine_round_outcome(7, 8), GameRules.RoundOutcome.TIE, "7-8 is a tie")
	_assert_eq(GameRules.determine_round_outcome(6, 9), GameRules.RoundOutcome.NON_DEALER_WIN, "Caller 9 wins")

func _test_full_15_trick_simulation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var deck := Deck.create_saat_aath_deck()
	Deck.shuffle_cards(deck, rng)

	var p0_hand: Array[CardData] = []
	var p1_hand: Array[CardData] = []
	for i in range(5):
		p0_hand.append(deck.pop_back())
		p1_hand.append(deck.pop_back())

	# p0 is dealer, p1 is caller
	var trump := AIPlayer.choose_trump(p1_hand)

	var p0_down: Array[CardData] = []
	var p0_up: Array[CardData] = []
	var p1_down: Array[CardData] = []
	var p1_up: Array[CardData] = []
	for i in range(5):
		p0_down.append(deck.pop_back())
		p0_up.append(deck.pop_back())
		p1_down.append(deck.pop_back())
		p1_up.append(deck.pop_back())

	_assert_eq(deck.size(), 0, "All 30 cards must be dealt")

	var tricks := [0, 0]
	var leader := 1 # non-dealer leads first

	for t in range(15):
		var avail_lead := _sim_avail(p0_hand if leader == 0 else p1_hand, p0_up if leader == 0 else p1_up)
		var lead_card := AIPlayer.choose_card(avail_lead, null, trump, p0_up if leader == 0 else p1_up)
		_sim_consume(lead_card, p0_hand if leader == 0 else p1_hand, p0_up if leader == 0 else p1_up, p0_down if leader == 0 else p1_down)

		var follower := 1 - leader
		var avail_follow := _sim_avail(p0_hand if follower == 0 else p1_hand, p0_up if follower == 0 else p1_up)
		var follow_card := AIPlayer.choose_card(avail_follow, lead_card, trump, p0_up if follower == 0 else p1_up)
		_sim_consume(follow_card, p0_hand if follower == 0 else p1_hand, p0_up if follower == 0 else p1_up, p0_down if follower == 0 else p1_down)

		# Flip revealed table cards at end of trick
		_sim_reveal(p0_up, p0_down)
		_sim_reveal(p1_up, p1_down)

		var res := GameRules.resolve_trick(lead_card, follow_card, trump)
		var winner := leader if res == 0 else follower
		tricks[winner] += 1
		leader = winner

	_assert_eq(tricks[0] + tricks[1], 15, "Total tricks must equal 15")
	_assert_eq(p0_hand.size(), 0, "P0 hand empty")
	_assert_eq(p1_hand.size(), 0, "P1 hand empty")

func _sim_avail(hand: Array[CardData], up: Array[CardData]) -> Array[CardData]:
	var res: Array[CardData] = []
	for c in hand:
		res.append(c)
	for c in up:
		if c != null:
			res.append(c)
	return res

func _sim_consume(card: CardData, hand: Array[CardData], up: Array[CardData], _down: Array[CardData]) -> void:
	for i in range(hand.size()):
		if hand[i].equals(card):
			hand.remove_at(i)
			return
	for i in range(up.size()):
		if up[i] != null and up[i].equals(card):
			up[i] = null
			return

func _sim_reveal(up: Array[CardData], down: Array[CardData]) -> void:
	for i in range(5):
		if up[i] == null and down[i] != null:
			up[i] = down[i]
			down[i] = null

func _test_main_scene_instantiation() -> void:
	for scene_path in ["res://scenes/main_menu.tscn", "res://scenes/main_table.tscn"]:
		var packed := ResourceLoader.load(scene_path) as PackedScene
		_assert_true(packed != null, "%s must load cleanly" % scene_path)
		if packed != null:
			var inst := packed.instantiate()
			_assert_true(inst != null, "%s must instantiate cleanly" % scene_path)
			if inst != null:
				inst.free()

func _test_network_link_parsing() -> void:
	const NM := preload("res://scripts/core/network_manager.gd")
	_assert_eq(NM.parse_join_link("127.0.0.1:8910"), "ws://127.0.0.1:8910", "host:port -> ws://")
	_assert_eq(NM.parse_join_link("wss://my-tunnel.trycloudflare.com"), "wss://my-tunnel.trycloudflare.com", "wss:// preserved")
	_assert_eq(NM.parse_join_link("https://gaurav.itch.io/saat-aath?join=wss%3A%2F%2Fabc.trycloudflare.com"), "wss://abc.trycloudflare.com", "extract ?join= param")
	_assert_eq(NM.build_invite_link("wss://abc.trycloudflare.com", 8910), "wss://abc.trycloudflare.com", "build_invite_link preserves wss://")
