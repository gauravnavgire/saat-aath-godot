class_name Deck
extends RefCounted

## Builds the standard 30-card Saat-Aath (7-8) deck:
## - A, K, Q, J, 10, 9, 8 of all 4 suits (28 cards)
## - 7♥ and 7♠ (2 cards)
## Total = 30 cards.
static func create_saat_aath_deck() -> Array[CardData]:
	var cards: Array[CardData] = []
	var all_suits := [
		CardData.Suit.SPADES,
		CardData.Suit.HEARTS,
		CardData.Suit.DIAMONDS,
		CardData.Suit.CLUBS,
	]
	var high_ranks := [
		CardData.Rank.EIGHT,
		CardData.Rank.NINE,
		CardData.Rank.TEN,
		CardData.Rank.JACK,
		CardData.Rank.QUEEN,
		CardData.Rank.KING,
		CardData.Rank.ACE,
	]

	for s in all_suits:
		for r in high_ranks:
			cards.append(CardData.new(s, r))

	# Only 7♥ and 7♠ are included in the 30-card pack
	cards.append(CardData.new(CardData.Suit.HEARTS, CardData.Rank.SEVEN))
	cards.append(CardData.new(CardData.Suit.SPADES, CardData.Rank.SEVEN))
	return cards

static func shuffle_cards(cards: Array[CardData], rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		cards.shuffle()
		return
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := cards[i]
		cards[i] = cards[j]
		cards[j] = tmp
