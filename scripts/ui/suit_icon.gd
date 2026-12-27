class_name SuitIcon
extends Control

var suit: CardData.Suit = CardData.Suit.SPADES
var icon_color: Color = Color("#0f172a")

func _init(p_suit: CardData.Suit = CardData.Suit.SPADES, p_size: Vector2 = Vector2(24, 24)) -> void:
	suit = p_suit
	custom_minimum_size = p_size
	size = p_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_suit(p_suit: CardData.Suit) -> void:
	suit = p_suit
	icon_color = Color("#dc2626") if (suit == CardData.Suit.HEARTS or suit == CardData.Suit.DIAMONDS) else Color("#0f172a")
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var cx := w * 0.5
	var cy := h * 0.5
	var s := minf(w, h)

	match suit:
		CardData.Suit.DIAMONDS:
			var pts := PackedVector2Array([
				Vector2(cx, cy - s * 0.44),
				Vector2(cx + s * 0.36, cy),
				Vector2(cx, cy + s * 0.44),
				Vector2(cx - s * 0.36, cy),
			])
			draw_colored_polygon(pts, icon_color)

		CardData.Suit.HEARTS:
			var r := s * 0.21
			draw_circle(Vector2(cx - r * 0.95, cy - s * 0.12), r, icon_color)
			draw_circle(Vector2(cx + r * 0.95, cy - s * 0.12), r, icon_color)
			var tri := PackedVector2Array([
				Vector2(cx - r * 1.92, cy - s * 0.05),
				Vector2(cx + r * 1.92, cy - s * 0.05),
				Vector2(cx, cy + s * 0.42),
			])
			draw_colored_polygon(tri, icon_color)

		CardData.Suit.SPADES:
			var r := s * 0.20
			draw_circle(Vector2(cx - r * 0.92, cy + s * 0.06), r, icon_color)
			draw_circle(Vector2(cx + r * 0.92, cy + s * 0.06), r, icon_color)
			var tip := PackedVector2Array([
				Vector2(cx, cy - s * 0.43),
				Vector2(cx + r * 1.88, cy + s * 0.04),
				Vector2(cx - r * 1.88, cy + s * 0.04),
			])
			draw_colored_polygon(tip, icon_color)
			var stem := PackedVector2Array([
				Vector2(cx, cy + s * 0.05),
				Vector2(cx + s * 0.15, cy + s * 0.42),
				Vector2(cx - s * 0.15, cy + s * 0.42),
			])
			draw_colored_polygon(stem, icon_color)

		CardData.Suit.CLUBS:
			var r := s * 0.19
			draw_circle(Vector2(cx, cy - s * 0.20), r, icon_color)
			draw_circle(Vector2(cx - r * 1.05, cy + s * 0.08), r, icon_color)
			draw_circle(Vector2(cx + r * 1.05, cy + s * 0.08), r, icon_color)
			var center_fill := PackedVector2Array([
				Vector2(cx, cy - s * 0.12),
				Vector2(cx + r * 0.8, cy + s * 0.08),
				Vector2(cx - r * 0.8, cy + s * 0.08),
			])
			draw_colored_polygon(center_fill, icon_color)
			var stem := PackedVector2Array([
				Vector2(cx, cy + s * 0.06),
				Vector2(cx + s * 0.14, cy + s * 0.42),
				Vector2(cx - s * 0.14, cy + s * 0.42),
			])
			draw_colored_polygon(stem, icon_color)
