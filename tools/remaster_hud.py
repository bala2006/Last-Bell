"""One-time migration of the HUD specification to the side-panel layout."""
from pathlib import Path
import re
root = Path(__file__).resolve().parents[1]
source = (root / 'src/ui/hud.gd').read_text(encoding='utf-8')
def function(name, body):
    global source
    source = re.sub(r'^func ' + name + r'\(.*?(?=^func |\Z)', body.strip() + '\n\n\n', source, flags=re.S | re.M)

source = source.replace('var _rules_row: HBoxContainer', 'var _rules_row: VBoxContainer')
source = source.replace('var _coin_flying = false', '')
source = source.replace('var _red_state = "green"', '''var _red_state = "green"
var _rule_time = 0.0
var _countdown_time = 0.0
var _mode_panel: Control
var _clock_panel: Control
var _map_panel: Control
var _status_panel: Control
var _actions_panel: Control
var _rule_panel: Control
var _coin_flying = false
var _layout_size = Vector2.ZERO''')
source = source.replace('\tset_game_visible(false)', '\t_layout()\n\tget_viewport().size_changed.connect(_layout)\n\tset_game_visible(false)', 1)
source = source.replace('_mode_icon = UiKit.icon("crown", 40', '_mode_icon = UiKit.icon("crown", 24')
source = source.replace('"SURVIVAL RECESS", 22', '"SURVIVAL RECESS", 18').replace('"LAST ONE STANDING", 14', '"LAST ONE STANDING", 12')
source = source.replace('\t_anchor(panel, Control.PRESET_TOP_LEFT, Vector2(20, 18))', '\t_mode_panel = panel\n\t_anchor(panel, Control.PRESET_TOP_LEFT, Vector2(20, 18))')
source = source.replace('\t_rules_row = UiKit.hbox(6)\n\t_rules_row.alignment = BoxContainer.ALIGNMENT_CENTER\n\tcolumn.add_child(_rules_row)', '\t_rules_row = UiKit.vbox(4)\n\t_rule_panel = _rules_row\n\troot.add_child(_rules_row)\n\t_clock_panel = column')
source = source.replace('\t_anchor(column, Control.PRESET_TOP_RIGHT, Vector2(-18, 16))', '\t_map_panel = column\n\t_anchor(column, Control.PRESET_TOP_RIGHT, Vector2(-18, 16))')
source = source.replace('\tcolumn.add_child(_feed)', '\troot.add_child(_feed)')
source = source.replace('\t_anchor(column, Control.PRESET_BOTTOM_LEFT, Vector2(20, -390 if Settings.use_touch() else -20))', '\t_status_panel = column\n\t_anchor(column, Control.PRESET_BOTTOM_LEFT, Vector2(20, -20))')
source = source.replace('\t_anchor(column, Control.PRESET_BOTTOM_RIGHT, Vector2(-24, -22))', '\t_actions_panel = column\n\t_anchor(column, Control.PRESET_BOTTOM_RIGHT, Vector2(-24, -22))')
source = source.replace('"POINTS", 18', '"POINTS", 14').replace('"15", 38', '"15", 28')
source = source.replace('row.add_child(UiKit.icon("crown", 40', 'row.add_child(UiKit.icon("crown", 26')
source = source.replace('_banner_icon = UiKit.icon("bell", 52', '_banner_icon = UiKit.icon("bell", 24')
source = source.replace('_banner_title = UiKit.title_label("RECESS!", 40)', '_banner_title = UiKit.label("RECESS!", 20, UiKit.GOLD, 700)\n\t_banner_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART\n\t_banner_title.custom_minimum_size.x = 206')
source = source.replace('_banner_sub = UiKit.label("", 18', '_banner_sub = UiKit.label("", 15').replace('_banner_sub.custom_minimum_size.x = 380', '_banner_sub.custom_minimum_size.x = 206')
source = source.replace('_rule_card.custom_minimum_size = Vector2(440, 0)', '_rule_card.custom_minimum_size = Vector2(270, 0)')
source = source.replace('_objective_label = UiKit.label("", 20, UiKit.TEXT, 700)', '_objective_label = UiKit.label("", 17, UiKit.TEXT, 700)\n\t_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART\n\t_objective_label.custom_minimum_size.x = 212')
source = source.replace('Vector2(0, 92)', 'Vector2(20, 148)')
source = source.replace('_fuse_bar.custom_minimum_size.x = 220', '_fuse_bar.custom_minimum_size.x = 160')
source = re.sub(r'\tspectate.pressed.connect\(func\(\) -> void:.*?Input.MOUSE_MODE_CAPTURED\)', '\tspectate.pressed.connect(_spectate)', source, flags=re.S)
source = source.replace('results.pressed.connect(func() -> void: g.leave_after_elimination())', 'results.pressed.connect(g.leave_after_elimination)')
source = source.replace('\t_clock += delta', '''\t_clock += delta
\t_rule_time = maxf(0.0, _rule_time - delta)
\t_rule_card.visible = _rule_time > 0.0
\tif _countdown_time > 0.0:
\t\t_countdown_time -= delta
\t\tif _countdown_time <= 0.0:
\t\t\t_countdown.visible = false
\tif _layout_size != root.get_viewport_rect().size:
\t\t_layout()''', 1)
source = source.replace('\t_refresh = 0.1', '\t_refresh = 0.1\n\t_layout()')
source = source.replace('\t\t_fuse.position.x = (root.size.x - _fuse.size.x) * 0.5 + (sin(_clock * 50.0) * 3.0 if urgent else 0.0)', '\t\t_fuse_label.add_theme_color_override("font_color", UiKit.RED if urgent else UiKit.GOLD)')
source = source.replace('\t\t_next_chip.scale', '\t\t_next_chip.scale')
function('announce', '''func announce(title: String, sub: String, color: Color, priority := 1, icon := "") -> void:
\tif _banner.visible and _banner_time > 0.0 and priority < _banner_priority:
\t\treturn
\t_banner_title.text = title
\t_banner_title.add_theme_color_override("font_color", color)
\t_banner_sub.text = sub
\t_banner_sub.visible = sub != ""
\t_banner_icon.visible = icon != ""
\t_banner_icon.set("kind", icon)
\t_banner_icon.set("color", color)
\t_banner.visible = true
\t_banner_time = 3.2 if priority >= 3 else 2.2
\t_banner_priority = priority
\t_layout()''')
function('show_countdown', '''func show_countdown(n: int) -> void:
\t_countdown.text = str(n) if n > 0 else "GO!"
\t_countdown.add_theme_color_override("font_color", UiKit.GOLD if n > 0 else UiKit.GREEN)
\t_countdown.visible = true
\t_countdown_time = 0.7 if n <= 0 else 0.0
\tUiKit.pop(_countdown, 1.2, 0.2)''')
function('bell_rang', '''func bell_rang(added: String, removed: String) -> void:
\tif added == "" and removed == "":
\t\treturn
\tfor child in _rule_card.get_children():
\t\t_rule_card.remove_child(child)
\t\tchild.queue_free()
\tvar rule = added if added != "" else removed
\tvar info = Rules.info(rule)
\tvar color = Rules.color(rule) if added != "" else UiKit.GREEN
\tvar col = UiKit.vbox(5)
\t_rule_card.add_child(col)
\tcol.add_child(UiKit.label("BELL UPDATE  /  NEW RULE" if added != "" else "BELL UPDATE  /  RULE LIFTED", 12, UiKit.MUTED, 600))
\tcol.add_child(UiKit.label(rule, 23, color, 700))
\tvar desc = UiKit.label(info["desc"] if added != "" else "Rule removed. Keep moving!", 16, UiKit.TEXT, 500)
\tdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
\tdesc.custom_minimum_size.x = 238
\tcol.add_child(desc)
\tif added != "" and removed != "":
\t\tcol.add_child(UiKit.label("Lifted: " + removed, 13, UiKit.GREEN))
\t_rule_card.add_theme_stylebox_override("panel", UiKit.style(Color(0.025, 0.055, 0.09, 0.94), 12, 2, color, 14))
\t_rule_card.visible = true
\t_rule_card.size = Vector2(270, 0)
\t_rule_time = 5.0
\trefresh_rules()
\t_layout()''')
function('toast', '''func toast(text: String, color: Color, icon := "") -> void:
\tfeed(text, color)''')
function('coin_pop', '''func coin_pop(world_position: Vector3, amount: int) -> void:
\t_coins_shown = g.player.coins
\tUiKit.chip_text(_coins_chip, str(_coins_shown))
\tUiKit.pop(_coins_chip, 1.08, 0.15)''')
source += '''
func _spectate() -> void:
\t_eliminated.visible = false
\tif not Settings.use_touch():
\t\tInput.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _layout() -> void:
\tif root == null:
\t\treturn
\tvar view = root.get_viewport_rect().size
\t_layout_size = view
\tvar mobile = Settings.use_touch()
\tvar inset = Vector2(18, 18)
\tif Settings.is_mobile():
\t\tvar safe = DisplayServer.get_display_safe_area()
\t\tvar screen = DisplayServer.screen_get_size()
\t\tif screen.x > 0 and safe.size.x > 0:
\t\t\tinset.x += safe.position.x * view.x / screen.x
\t\t\tinset.y += (screen.x - safe.end.x) * view.x / screen.x
\tvar map_size = 112.0 if mobile else 148.0
\tminimap.custom_minimum_size = Vector2(map_size, map_size)
\tminimap.size = minimap.custom_minimum_size
\t_mode_panel.position = Vector2(inset.x, 16)
\t_clock_panel.position = Vector2((view.x - _clock_panel.size.x) * 0.5, 14)
\t_map_panel.position = Vector2(view.x - inset.y - _map_panel.size.x, 16)
\t_rule_panel.position = Vector2(inset.x, 82)
\t_objective.position = Vector2(inset.x, 92 + _rule_panel.size.y)
\t_rule_card.position = Vector2(view.x - inset.y - 274, map_size + 32)
\t_banner.position = Vector2(view.x - inset.y - _banner.size.x, map_size + 42 + (_rule_card.size.y + 10 if _rule_card.visible else 0))
\t_banner.visible = _banner_time > 0.0 and (not mobile or not _rule_card.visible or _banner_priority >= 3)
\tif mobile and _rule_card.visible and _banner_priority >= 3 and _banner_time > 0.0:
\t\t_rule_card.visible = false
\t\t_banner.position.y = map_size + 32
\t_status_panel.position = Vector2(inset.x, view.y - _status_panel.size.y - (276 if mobile else 18))
\t_actions_panel.position = Vector2(view.x - inset.y - _actions_panel.size.x, view.y - _actions_panel.size.y - 18)
\t_fuse.position = Vector2(inset.x, _status_panel.position.y - _fuse.size.y - 8)
\t_feed.visible = not mobile
\t_feed.position = Vector2(inset.x, view.y - _status_panel.size.y - _feed.size.y - 32)
\t_fps.position = Vector2(inset.x, view.y - 20)
\t_eliminated.position = (view - _eliminated.size) * 0.5
\t_countdown.position = (view - _countdown.size) * 0.5
'''
(root / 'native/spec/hud.gd').write_text(source, encoding='utf-8')
