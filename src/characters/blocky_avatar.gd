extends LastBellAvatar
## Logic is compiled from native/spec/blocky_avatar.gd.
const Cosmetics = preload("res://src/characters/cosmetics.gd")
const PX := 0.06
const BUBBLE_SHADER := "\nshader_type spatial;\nrender_mode unshaded, cull_back, depth_draw_never, blend_add, shadows_disabled;\nuniform vec4 tint : source_color = vec4(0.66, 0.45, 1.0, 1.0);\nvoid fragment() {\n\tfloat rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);\n\tfloat bands = 0.5 + 0.5 * sin(TIME * 5.0 + UV.y * 36.0);\n\tALBEDO = tint.rgb * (0.06 + rim * (1.4 + bands * 0.5));\n}\n"
