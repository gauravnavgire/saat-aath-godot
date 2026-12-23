class_name CardData
extends RefCounted

enum Suit {
	SPADES = 0,
	HEARTS = 1,
	DIAMONDS = 2,
	CLUBS = 3,
}

enum Rank {
	SEVEN = 7,
	EIGHT = 8,
	NINE = 9,
	TEN = 10,
	JACK = 11,
	QUEEN = 12,
	KING = 13,
	ACE = 14,
}

var suit: Suit
var rank: Rank

func _init(p_suit: Suit = Suit.SPADES, p_rank: Rank = Rank.ACE) -> void:
	suit = p_suit
	rank = p_rank

func is_top_trump() -> bool:
	return rank == Rank.SEVEN and (suit == Suit.HEARTS or suit == Suit.SPADES)

func get_effective_suit(trump_suit: Suit) -> Suit:
	if is_top_trump():
		return trump_suit
	return suit

func is_trump(trump_suit: Suit) -> bool:
	return get_effective_suit(trump_suit) == trump_suit

## Returns comparable power within the trump suit (higher wins).
## 7♥ = 100, 7♠ = 99, A..8 of trump = 14..8, non-trump = 0.
func get_trump_power(trump_suit: Suit) -> int:
	if rank == Rank.SEVEN:
		if suit == Suit.HEARTS:
			return 100
		if suit == Suit.SPADES:
			return 99
	if suit == trump_suit:
		return int(rank)
	return 0

func is_red() -> bool:
	return suit == Suit.HEARTS or suit == Suit.DIAMONDS

func get_suit_symbol() -> String:
	return suit_to_symbol(suit)

func get_suit_name() -> String:
	return suit_to_name(suit)

func get_rank_label() -> String:
	match rank:
		Rank.SEVEN:
			return "7"
		Rank.EIGHT:
			return "8"
		Rank.NINE:
			return "9"
		Rank.TEN:
			return "10"
		Rank.JACK:
			return "J"
		Rank.QUEEN:
			return "Q"
		Rank.KING:
			return "K"
		Rank.ACE:
			return "A"
		_:
			return str(int(rank))

func get_display_name() -> String:
	return "%s%s" % [get_rank_label(), get_suit_symbol()]

func equals(other: CardData) -> bool:
	if other == null:
		return false
	return suit == other.suit and rank == other.rank

static func suit_to_symbol(s: Suit) -> String:
	match s:
		Suit.SPADES:
			return "♠"
		Suit.HEARTS:
			return "♥"
		Suit.DIAMONDS:
			return "♦"
		Suit.CLUBS:
			return "♣"
		_:
			return "?"

static func suit_to_name(s: Suit) -> String:
	match s:
		Suit.SPADES:
			return "Spades"
		Suit.HEARTS:
			return "Hearts"
		Suit.DIAMONDS:
			return "Diamonds"
		Suit.CLUBS:
			return "Clubs"
		_:
			return "Unknown"
