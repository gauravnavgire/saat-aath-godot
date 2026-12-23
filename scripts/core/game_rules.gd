class_name GameRules
extends RefCounted

const TOTAL_TRICKS := 15
const DEALER_TARGET := 7
const NON_DEALER_TARGET := 8

enum RoundOutcome {
	DEALER_WIN,
	NON_DEALER_WIN,
	TIE,
}

## Returns the subset of `available_cards` that are legal to play.
## If `led_card` is null (player is leading), all available cards are legal.
## Otherwise, the player must follow the effective suit of `led_card` if possible.
## Note: 7♥ and 7♠ always belong to `trump_suit` (effective suit), not their printed suit.
static func get_legal_moves(
	available_cards: Array[CardData],
	led_card: CardData,
	trump_suit: CardData.Suit
) -> Array[CardData]:
	if led_card == null:
		return available_cards.duplicate()

	var led_suit := led_card.get_effective_suit(trump_suit)
	var matching: Array[CardData] = []
	for card in available_cards:
		if card.get_effective_suit(trump_suit) == led_suit:
			matching.append(card)

	if matching.is_empty():
		return available_cards.duplicate()
	return matching

static func is_card_legal(
	card: CardData,
	available_cards: Array[CardData],
	led_card: CardData,
	trump_suit: CardData.Suit
) -> bool:
	var legal := get_legal_moves(available_cards, led_card, trump_suit)
	for c in legal:
		if c.equals(card):
			return true
	return false

## Resolves a 2-card trick.
## Returns 0 if `lead_card` wins, or 1 if `follow_card` wins.
static func resolve_trick(
	lead_card: CardData,
	follow_card: CardData,
	trump_suit: CardData.Suit
) -> int:
	var lead_is_trump := lead_card.is_trump(trump_suit)
	var follow_is_trump := follow_card.is_trump(trump_suit)

	if lead_is_trump and follow_is_trump:
		if follow_card.get_trump_power(trump_suit) > lead_card.get_trump_power(trump_suit):
			return 1
		return 0

	if follow_is_trump and not lead_is_trump:
		return 1

	if lead_is_trump and not follow_is_trump:
		return 0

	# Neither card is trump.
	# If same suit, higher rank wins; if different suits, lead_card wins.
	if follow_card.suit == lead_card.suit:
		if int(follow_card.rank) > int(lead_card.rank):
			return 1
	return 0

## Evaluates round winner based on Pagat 7-8 rules:
## - Dealer wins if dealer_tricks > 7 (8 or more)
## - Non-dealer wins if non_dealer_tricks > 8 (9 or more)
## - Exactly 7 and 8 is a tie.
static func determine_round_outcome(dealer_tricks: int, non_dealer_tricks: int) -> RoundOutcome:
	if dealer_tricks > DEALER_TARGET:
		return RoundOutcome.DEALER_WIN
	if non_dealer_tricks > NON_DEALER_TARGET:
		return RoundOutcome.NON_DEALER_WIN
	return RoundOutcome.TIE

## Sorts cards nicely for hand display: grouped by suit (♠, ♥, ♣, ♦), high to low.
static func sort_hand_cards(cards: Array[CardData], trump_suit: CardData.Suit = CardData.Suit.SPADES, use_trump_order: bool = false) -> void:
	cards.sort_custom(func(a: CardData, b: CardData) -> bool:
		if use_trump_order:
			var a_tr := a.is_trump(trump_suit)
			var b_tr := b.is_trump(trump_suit)
			if a_tr != b_tr:
				return a_tr
			if a_tr and b_tr:
				return a.get_trump_power(trump_suit) > b.get_trump_power(trump_suit)
		if a.suit != b.suit:
			return int(a.suit) < int(b.suit)
		return int(a.rank) > int(b.rank)
	)
