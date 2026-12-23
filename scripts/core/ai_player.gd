class_name AIPlayer
extends RefCounted

## Chooses the strongest trump suit from the initial 5-card hand.
## Note: 7♥ and 7♠ are always trumps regardless of suit, so we evaluate
## the remaining cards in each candidate suit.
static func choose_trump(five_cards: Array[CardData]) -> CardData.Suit:
	var best_suit := CardData.Suit.SPADES
	var best_score := -1.0

	for s in [
		CardData.Suit.SPADES,
		CardData.Suit.HEARTS,
		CardData.Suit.DIAMONDS,
		CardData.Suit.CLUBS,
	]:
		var score := 0.0
		var count := 0
		for card in five_cards:
			if card.is_top_trump():
				continue
			if card.suit == s:
				count += 1
				match card.rank:
					CardData.Rank.ACE:
						score += 4.5
					CardData.Rank.KING:
						score += 3.2
					CardData.Rank.QUEEN:
						score += 2.2
					CardData.Rank.JACK:
						score += 1.4
					CardData.Rank.TEN:
						score += 0.8
					_:
						score += 0.4
		# Bonus for suit length
		score += float(count) * 1.8
		if score > best_score:
			best_score = score
			best_suit = s

	return best_suit

## Chooses a legal card to play given the current trick state.
static func choose_card(
	available_cards: Array[CardData],
	led_card: CardData,
	trump_suit: CardData.Suit,
	table_face_up_cards: Array[CardData] = []
) -> CardData:
	var legal := GameRules.get_legal_moves(available_cards, led_card, trump_suit)
	if legal.is_empty():
		return null
	if legal.size() == 1:
		return legal[0]

	if led_card == null:
		return _choose_lead_card(legal, trump_suit, table_face_up_cards)
	else:
		return _choose_follow_card(legal, led_card, trump_suit, table_face_up_cards)

static func _choose_lead_card(
	legal: Array[CardData],
	trump_suit: CardData.Suit,
	table_face_up_cards: Array[CardData]
) -> CardData:
	var trump_count := 0
	for c in legal:
		if c.is_trump(trump_suit):
			trump_count += 1

	var best_card := legal[0]
	var best_score := -9999.0

	for card in legal:
		var score := 0.0
		var is_tr := card.is_trump(trump_suit)
		var on_table := _array_has_card(table_face_up_cards, card)

		if not is_tr:
			# Cash non-trump Aces first
			if card.rank == CardData.Rank.ACE:
				score += 50.0
			elif card.rank == CardData.Rank.KING:
				score += 22.0
			elif card.rank == CardData.Rank.QUEEN:
				score += 12.0
			else:
				# Low cards: good to uncover table cards or shed weak cards
				score += 15.0 - float(int(card.rank))
		else:
			# Lead top trumps if we have decent trump depth
			var power := card.get_trump_power(trump_suit)
			if power >= 99 and trump_count >= 2:
				score += 42.0
			elif card.rank == CardData.Rank.ACE and trump_count >= 3:
				score += 36.0
			else:
				# Prefer not to waste mid trumps leading unless forced
				score += 5.0 - float(power) * 0.2

		# Slight preference for playing face-up table cards to reveal hidden ones
		if on_table:
			score += 2.5

		if score > best_score:
			best_score = score
			best_card = card

	return best_card

static func _choose_follow_card(
	legal: Array[CardData],
	led_card: CardData,
	trump_suit: CardData.Suit,
	table_face_up_cards: Array[CardData]
) -> CardData:
	var winners: Array[CardData] = []
	var losers: Array[CardData] = []

	for card in legal:
		if GameRules.resolve_trick(led_card, card, trump_suit) == 1:
			winners.append(card)
		else:
			losers.append(card)

	if not winners.is_empty():
		# Pick the cheapest winning card
		var best_win := winners[0]
		var lowest_cost := _card_keep_value(best_win, trump_suit, table_face_up_cards)
		for w in winners:
			var cost := _card_keep_value(w, trump_suit, table_face_up_cards)
			if cost < lowest_cost:
				lowest_cost = cost
				best_win = w
		return best_win

	# Cannot win: throw the least valuable card
	var best_dump := losers[0]
	var lowest_val := _card_keep_value(best_dump, trump_suit, table_face_up_cards)
	for l in losers:
		var val := _card_keep_value(l, trump_suit, table_face_up_cards)
		if val < lowest_val:
			lowest_val = val
			best_dump = l
	return best_dump

static func _card_keep_value(
	card: CardData,
	trump_suit: CardData.Suit,
	table_face_up_cards: Array[CardData]
) -> float:
	var val := 0.0
	if card.is_trump(trump_suit):
		val = 100.0 + float(card.get_trump_power(trump_suit))
	else:
		val = float(int(card.rank))
	# Slightly cheaper to spend a table face-up card (reveals hidden card)
	if _array_has_card(table_face_up_cards, card):
		val -= 0.4
	return val

static func _array_has_card(arr: Array[CardData], target: CardData) -> bool:
	if target == null:
		return false
	for c in arr:
		if c != null and c.equals(target):
			return true
	return false
