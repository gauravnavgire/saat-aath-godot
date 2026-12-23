# Saat-Aath (7-8) — Godot 4 2D Card Game

A 2D Godot 4.3 implementation of **Saat-Aath (7-8)**, the classic two-player Indian trick-taking card game, following the rules documented on [Pagat](https://www.pagat.com/quotawhist/7-8.html).

## Rules Summary
- **30-Card Pack**: `A, K, Q, J, 10, 9, 8` of all 4 suits, plus `7♥` and `7♠`.
- **Top Trumps**: `7♥` is always the highest trump and `7♠` is always the second-highest trump, regardless of which suit is chosen as trump. Both 7s count as belonging to the trump suit when following suit.
- **Deal & Quotas**:
  - 5 cards are dealt to each player's hand. The **Non-Dealer (Caller)** chooses the trump suit.
  - 5 face-down and 5 face-up table cards are then dealt to each player (15 cards total each).
  - **Dealer** needs **more than 7** tricks (`8+`) to win; **Non-Dealer** needs **more than 8** tricks (`9+`) to win. `7–8` is a tie.
- **Play**: Non-Dealer leads first. Players may play from their hand or face-up table stacks, following the suit led if possible. When a face-up table card is played, the face-down card beneath it flips face-up after the trick.

## Running the Game
Open `project.godot` in **Godot 4.3+** and press **F5**, or run from the command line:
```bash
godot --path .
```

## Running Headless Tests
```bash
godot --headless --path . --script res://tests/test_rules.gd
```
