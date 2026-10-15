extends LastBellHud
## Logic is compiled from native/spec/hud.gd.
const UiKit = preload("res://src/ui/ui_kit.gd")
const Widgets = preload("res://src/ui/widgets.gd")
const Minimap = preload("res://src/ui/minimap.gd")
const Rules = preload("res://src/data/rules.gd")
const Powers = preload("res://src/data/powers.gd")
const Balance = preload("res://src/game/match_balance.gd")
const INK := Color(0.16, 0.12, 0.31, 0.9)
const INK_SOLID := Color(0.13, 0.09, 0.26, 0.96)
