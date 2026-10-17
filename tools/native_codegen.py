"""Compile the frozen Last Bell gameplay specifications into a Godot C++ extension.

This deliberately supports only the expression and statement forms used by this
project. Unknown syntax fails the build instead of producing a partial port.
"""
from pathlib import Path
import json
import re

ROOT = Path(__file__).resolve().parents[1]
SPEC = ROOT / "native/spec"
OUT = ROOT / "native/src/generated"
CLASSES = {}
CURRENT = None
LOCALS = set()
GLOBAL_CONSTANTS = {}


def write_generated(path: Path, content: str) -> None:
    # Unchanged generated headers must not invalidate native translation units.
    if path.exists() and path.read_text(encoding="utf-8") == content:
        return
    path.write_text(content, encoding="utf-8")


def split_top(text, delimiter=","):
    result, start, depth, quote = [], 0, 0, None
    for i, char in enumerate(text):
        if quote:
            if char == quote and (i == 0 or text[i-1] != "\\"):
                quote = None
        elif char in "\"'":
            quote = char
        elif char in "([{":
            depth += 1
        elif char in ")]}":
            depth -= 1
        elif char == delimiter and depth == 0:
            result.append(text[start:i].strip())
            start = i + 1
    result.append(text[start:].strip())
    return result


TOKEN = re.compile(r'\s*("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|0x[0-9A-Fa-f]+|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?|[A-Za-z_]\w*|:=|==|!=|<=|>=|<<|>>|\*\*|&&|\|\||.)')
PREC = {"or": 1, "and": 2, "in": 3, "is": 3, "==": 3, "!=": 3, "<": 3, ">": 3, "<=": 3, ">=": 3, "|": 4, "^": 5, "&": 6, "<<": 7, ">>": 7, "+": 8, "-": 8, "*": 9, "/": 9, "%": 9, "as": 10}


class Parser:
    def __init__(self, source):
        self.tokens = TOKEN.findall(source)
        self.i = 0

    def peek(self):
        return self.tokens[self.i] if self.i < len(self.tokens) else ""

    def take(self, wanted=None):
        token = self.peek()
        if wanted and token != wanted:
            raise ValueError(f"Expected {wanted!r}, found {token!r}: {self.tokens}")
        self.i += 1
        return token

    def expression(self, minimum=0):
        token = self.take()
        if token in ["-", "+", "not", "~"]:
            left = ("unary", token, self.expression(10))
        elif token == "(":
            left = self.expression()
            self.take(")")
        elif token in ["[", "{"]:
            entries = []
            end = "]" if token == "[" else "}"
            while self.peek() != end:
                value = self.expression()
                if token == "{":
                    self.take(":")
                    value = (value, self.expression())
                entries.append(value)
                if self.peek() != ",":
                    break
                self.take(",")
            self.take(end)
            left = ("array" if token == "[" else "dict", entries)
        elif token[:1] in ["\"", "'"] or re.match(r"^\d", token):
            left = ("literal", token)
        else:
            left = ("name", token)
        while True:
            token = self.peek()
            if token == ".":
                self.take()
                left = ("member", left, self.take())
            elif token == "[":
                self.take()
                left = ("index", left, self.expression())
                self.take("]")
            elif token == "(":
                self.take()
                args = []
                while self.peek() != ")":
                    args.append(self.expression())
                    if self.peek() != ",":
                        break
                    self.take()
                self.take(")")
                left = ("call", left, args)
            elif token == "if" and minimum == 0:
                self.take()
                condition = self.expression(1)
                self.take("else")
                left = ("ternary", condition, left, self.expression())
            elif token == "not" and self.i + 1 < len(self.tokens) and self.tokens[self.i + 1] == "in":
                self.take(); self.take("in")
                left = ("unary", "not", ("binary", "in", left, self.expression(4)))
            elif token in PREC and PREC[token] >= minimum:
                self.take()
                left = ("binary", token, left, self.expression(PREC[token] + 1))
            else:
                break
        return left


def parse(source):
    parser = Parser(source.strip())
    result = parser.expression()
    if parser.peek():
        raise ValueError(f"Unconsumed expression: {source}: {parser.tokens[parser.i:]}")
    return result


def q(text):
    return json.dumps(text, ensure_ascii=True)


def emit(node):
    global LOCALS
    kind = node[0]
    if kind == "literal":
        token = node[1]
        if token[:1] in ["\"", "'"]:
            return "V(String::utf8(" + q(json.loads(token) if token[0] == '"' else token[1:-1]) + "))"
        return "V(int64_t(" + token + "))" if token.isdigit() or token.startswith("0x") else "V(" + token + ")"
    if kind == "name":
        name = node[1]
        if name in CURRENT.get("lambdas", {}):
            closure = CURRENT["lambdas"][name]
            previous = LOCALS.copy()
            LOCALS.update(closure["args"])
            body, stop = block(closure["body"], 0, 1)
            if stop != len(closure["body"]):
                raise ValueError("Incomplete closure: " + name)
            LOCALS = previous
            args = "".join(f"V l_{a}=args.size()>{i}?args[{i}]:V();" for i,a in enumerate(closure["args"]))
            owner = "nullptr" if CURRENT.get("static_context") else "this"
            return "make_callable(" + owner + ", [=](const std::vector<V>& args) mutable -> V {" + args + " ".join(body) + " return V();})"
        if name in GLOBAL_CONSTANTS:
            return "V(int64_t(" + str(GLOBAL_CONSTANTS[name]) + "))"
        if name.lower() == "inf":
            return "V(INFINITY)"
        if name.lower() == "nan":
            return "V(NAN)"
        if name in {"true": "true", "false": "false", "null": "V()", "self": "V(this)", "INF": "V(INFINITY)", "PI": "V(Math_PI)", "TAU": "V(Math_TAU)"}:
            return {"true": "V(true)", "false": "V(false)", "null": "V()", "self": "V(this)", "INF": "V(INFINITY)", "PI": "V(Math::PI)", "TAU": "V(Math::TAU)"}[name]
        if name in LOCALS:
            return "l_" + name
        if name in CURRENT.get("static_fields",{}):
            return "s_" + name + "()"
        if name in CURRENT["fields"]:
            return "V(f_" + name + ")"
        if name in CURRENT["constants"]:
            return "c_" + name + "()"
        if name in CURRENT["methods"]:
            return "V(Callable(this, " + q(name) + "))"
        if name in ["Sfx", "Settings", "Profile"]:
            return "autoload(" + ("nullptr" if CURRENT.get("static_context") else "this") + ", " + q(name) + ")"
        if name.isupper() and "_" in name:
            return "get(symbol(" + q(CURRENT["base"]) + "), " + q(name) + ")"
        return "symbol(" + q(name) + ")" if name[:1].isupper() or name in BUILTINS else "get(V(this), " + q(name) + ")"
    if kind == "member":
        return "get(" + emit(node[1]) + ", " + q(node[2]) + ")"
    if kind == "index":
        return "index(" + emit(node[1]) + ", " + emit(node[2]) + ")"
    if kind == "array":
        return "array({" + ", ".join(map(emit, node[1])) + "})"
    if kind == "dict":
        return "dictionary({" + ", ".join("{" + emit(k) + ", " + emit(v) + "}" for k, v in node[1]) + "})"
    if kind == "unary":
        if node[1] == "not":
            return "V(!truth(" + emit(node[2]) + "))"
        if node[1] == "+":
            return emit(node[2])
        return "unary(" + q(node[1]) + ", " + emit(node[2]) + ")"
    if kind == "ternary":
        return "(truth(" + emit(node[1]) + ") ? " + emit(node[2]) + " : " + emit(node[3]) + ")"
    if kind == "binary":
        operator, left, right = node[1:]
        if operator == "as":
            return emit(left)
        if operator in ["and", "or"]:
            return "V(truth(" + emit(left) + ") " + ("&&" if operator == "and" else "||") + " truth(" + emit(right) + "))"
        return "binary(" + q(operator) + ", " + emit(left) + ", " + emit(right) + ")"
    if kind == "call":
        subject, args = node[1:]
        encoded = ", ".join(map(emit, args))
        if subject[0] == "name":
            name = subject[1]
            if name in CURRENT["methods"]:
                return "m_" + name + "(" + encoded + ")"
            if name in BUILTINS:
                return "builtin(" + q(name) + ", {" + encoded + "})"
            return "invoke(V(this), " + q(name) + ", {" + encoded + "})"
        if subject[0] == "member":
            return "invoke(" + emit(subject[1]) + ", " + q(subject[2]) + ", {" + encoded + "})"
    raise ValueError(f"Unsupported AST: {node}")


BUILTINS = set("Vector2 Vector2i Vector3 Vector3i Vector4 Vector4i Color Basis Quaternion AABB Transform2D Transform3D Rect2 Rect2i Projection Array PackedByteArray PackedVector3Array PackedVector2Array PackedFloat32Array PackedInt32Array PackedColorArray float int bool str sin cos atan2 absf absi maxf maxi minf mini clampf clampi lerpf lerp_angle move_toward floori ceili roundi floorf exp fmod fposmod posmod snappedf randi range is_equal_approx is_instance_valid is_finite print push_error push_warning error_string typeof wrapf smoothstep pow sqrt randf randf_range randi_range deg_to_rad rad_to_deg lerp signf ease linear_to_db db_to_linear load preload hash round roundf ceilf abs sign signi clamp floor ceil log inverse_lerp remap".split())


def assign(node, value):
    if node[0] == "call":
        return value + ";"
    if node[0] == "ternary":
        return "if (truth(" + emit(node[1]) + ")) {" + assign(node[2], value) + "} else {" + assign(node[3], value) + "}"
    if node[0] == "binary" and node[1] == "as":
        return assign(node[2], value)
    if node[0] == "name":
        name = node[1]
        if name in LOCALS:
            return "l_" + name + " = " + value + ";"
        if name in CURRENT.get("static_fields",{}):
            return "s_" + name + "() = " + value + ";"
        if name in CURRENT["fields"]:
            return "f_" + name + " = " + cast(CURRENT["fields"][name][0], value) + ";"
        return "set(V(this), " + q(name) + ", " + value + ");"
    if node[0] in ["member", "index"]:
        parent = node[1]
        setter = "set" if node[0] == "member" else "put"
        key = q(node[2]) if node[0] == "member" else emit(node[2])
        replacement = setter + "(" + emit(parent) + ", " + key + ", " + value + ")"
        # Vector components and packed buffers have value semantics. Write back
        # the modified parent all the way to its owning native field or node.
        return assign(parent, replacement)
    raise ValueError(f"Unsupported assignment target: {node}")


def cast(typ, value):
    return value if typ == "Variant" else "static_cast<" + typ + ">(" + value + ")"


def block(lines, at, indentation):
    global LOCALS
    output = []
    while at < len(lines):
        depth, line, source_line = lines[at]
        if depth < indentation:
            break
        if depth > indentation:
            raise ValueError(f"Unexpected indent: {source_line}: {line}")
        if line.startswith(("if ", "elif ", "while ")):
            prefix, condition = line.split(" ", 1)
            cpp = "else if" if prefix == "elif" else prefix
            output.append(cpp + " (truth(" + emit(parse(condition[:-1])) + ")) {")
            body, at = block(lines, at + 1, indentation + 1)
            output.extend("  " + value for value in body)
            output.append("}")
            continue
        if line == "else:":
            output.append("else {")
            body, at = block(lines, at + 1, indentation + 1)
            output.extend("  " + value for value in body)
            output.append("}")
            continue
        if line.startswith("for "):
            name, expression = line[4:-1].split(" in ", 1)
            name = name.split(":")[0].strip()
            encoded = emit(parse(expression))
            LOCALS.add(name)
            output.append("for (V l_" + name + " : iterate(" + encoded + ")) {")
            body, at = block(lines, at + 1, indentation + 1)
            output.extend("  " + value for value in body)
            output.append("}")
            continue
        if line.startswith("match "):
            subject = emit(parse(line[6:-1]))
            at += 1
            first = True
            while at < len(lines) and lines[at][0] == indentation + 1:
                case = lines[at][1][:-1]
                checks = "true" if case == "_" else " || ".join("truth(binary(\"==\", " + subject + ", " + emit(parse(value)) + "))" for value in split_top(case))
                output.append(("if" if first else "else if") + " (" + checks + ") {")
                body, at = block(lines, at + 1, indentation + 2)
                output.extend("  " + value for value in body)
                output.append("}")
                first = False
            continue
        if line.startswith("var "):
            declaration = line[4:]
            match = re.match(r"(\w+)(?:\s*:\s*[^=]+?)?\s*(?::=|=)\s*(.*)$", declaration)
            if match:
                name, initializer = match.groups()
                encoded = emit(parse(initializer))
            else:
                name, encoded = declaration.split(":")[0].strip(), "V()"
            LOCALS.add(name)
            output.append("V l_" + name + " = " + encoded + ";")
        elif line == "return":
            output.append("return V();")
        elif line.startswith("return "):
            output.append("return " + emit(parse(line[7:])) + ";")
        elif line == "pass":
            pass
        elif line in ["break", "continue"]:
            output.append(line + ";")
        else:
            match = re.search(r"(?<![=!<>])\s(\+=|-=|\*=|/=|\|=|&=|%=|=)\s", line)
            if match:
                lhs = parse(line[:match.start()])
                rhs = emit(parse(line[match.end():]))
                if match[1] != "=":
                    rhs = "binary(" + q(match[1][0]) + ", " + emit(lhs) + ", " + rhs + ")"
                output.append(assign(lhs, rhs))
            else:
                ast = parse(line)
                if ast[0] == "call" and ast[1][0] == "member" and ast[1][2] in ["resize", "clear", "append", "append_array", "reverse", "sort", "fill"]:
                    subject = ast[1][1]
                    output.append(assign(subject, "mutate(" + emit(subject) + ", " + q(ast[1][2]) + ", {" + ", ".join(map(emit, ast[2])) + "})"))
                else:
                    output.append(emit(ast) + ";")
        at += 1
    return output, at


def clean(line):
    quoted = False
    for i, char in enumerate(line):
        if char == '"' and (i == 0 or line[i-1] != "\\"):
            quoted = not quoted
        if char == "#" and not quoted:
            return line[:i].rstrip()
    return line.rstrip()


def cpp_type(gdtype, value):
    types = {"int": "int64_t", "float": "double", "bool": "bool", "String": "String", "Dictionary": "Dictionary", "Vector3": "Vector3", "Vector2": "Vector2"}
    if gdtype.startswith("Array"):
        return "Array"
    if gdtype in types:
        return types[gdtype]
    if gdtype.startswith("Packed"):
        return gdtype
    if not gdtype:
        if value in ["true", "false"]:
            return "bool"
        if value.startswith('"'):
            return "String"
        if re.fullmatch(r"-?\d+", value):
            return "int64_t"
        if re.fullmatch(r"-?\d+\.\d+", value):
            return "double"
        if value.startswith("Vector3"):
            return "Vector3"
        if value.startswith("Vector2"):
            return "Vector2"
        if value.startswith("Packed"):
            return value.split("(")[0]
        if value.startswith("{"):
            return "Dictionary"
        if value.startswith("["):
            return "Array"
    return "Variant"


def read_class(stem, native, base, selected=None, excluded=()):
    source = (SPEC / (stem + ".gd")).read_text(encoding="utf-8")
    model = {"name": native, "base": base, "fields": {}, "constants": {}, "methods": {}, "stem": stem}
    from native_presentation import normalize, extract_lambdas
    static_fields = set(re.findall(r'^static var (\w+)',source,re.M))
    source, model["lambdas"] = extract_lambdas(source)
    lines = normalize(source).splitlines()
    i = 0
    while i < len(lines):
        line = clean(lines[i])
        if line.startswith("var "):
            name, rest = re.match(r"var (\w+)(.*)$", line).groups()
            halves = re.split(r"\s*(?::=|=)\s*", rest, maxsplit=1)
            typ = halves[0].strip().lstrip(":").strip()
            value = halves[1] if len(halves) > 1 else "null"
            value = value.strip() or "null"
            model["fields"][name] = (cpp_type((typ or "").strip(), value), value)
        elif line.startswith("const "):
            name, value = re.match(r"const (\w+).*?(?::=|=)\s*(.*)", line).groups()
            if value.startswith('"""'):
                i += 1
                while i < len(lines) and '"""' not in lines[i]:
                    i += 1
            else:
                model["constants"][name] = value
        elif line.startswith("enum Phase"):
            model["constants"]["Phase"] = '{"READY": 0, "PLAYING": 1, "PAUSED": 2, "FINISHED": 3}'
        elif re.match(r"(?:static )?func ", line):
            signature = re.match(r"(static )?func (\w+)\((.*)\)\s*(?:->.*?)?:", line)
            static, name, args = signature.groups()
            body = []
            pending = ""
            pending_depth = 0
            pending_line = 0
            i += 1
            while i < len(lines) and (lines[i].startswith("\t") or not clean(lines[i]).strip()):
                raw = clean(lines[i])
                if raw.strip():
                    if not pending:
                        pending_depth = len(raw) - len(raw.lstrip("\t"))
                        pending_line = i + 1
                    pending += " " + raw.strip()
                    tokens = TOKEN.findall(pending)
                    balance = sum(token in ["[", "(", "{"] for token in tokens) - sum(token in ["]", ")", "}"] for token in tokens)
                    if balance == 0:
                        body.append((pending_depth, pending.strip(), pending_line))
                        pending = ""
                i += 1
            if name not in excluded and (selected is None or name in selected):
                parameters = []
                for arg in split_top(args) if args.strip() else []:
                    arg_name = re.match(r"(\w+)", arg)[1]
                    halves = re.split(r"\s*(?::=|=)\s*", arg, maxsplit=1)
                    parameters.append((arg_name, halves[1] if len(halves) > 1 else ""))
                model["methods"][name] = {"args": parameters, "body": body, "static": bool(static)}
            continue
        i += 1
    CLASSES[stem] = model
    model["static_fields"] = {key:model["fields"].pop(key) for key in sorted(static_fields)}
    return model


def generate():
    global CURRENT, LOCALS
    OUT.mkdir(parents=True, exist_ok=True)
    api = json.loads((ROOT / "native/extension_api.json").read_text(encoding="utf-8"))
    GLOBAL_CONSTANTS.update((item["name"],item["value"]) for enum in api["global_enums"] for item in enum["values"])
    BUILTINS.update(cls["name"] for cls in api["builtin_classes"])
    specs = [
        ("actor", "LastBellActor", "RefCounted", None, ()),
        ("match_state", "LastBellMatchState", "RefCounted", None, ("standings",)),
        ("schoolyard_navigation", "LastBellNavigation", "RefCounted", None, ()),
        ("bot_brain", "LastBellBotBrain", "RefCounted", None, ()),
        ("power_system", "LastBellPowerSystem", "RefCounted", None, ()),
        ("pickups", "LastBellPickups", "Node3D", None, ("build", "_glow_mat", "_build_coins")),
        ("game", "LastBellSimulation", "Node3D", set("set_giant balance_time _physics_process _countdown_tick _threat_audio _update_actor _control_wish _player_wish cam_forward camera_actor cycle_spectator is_it it_actors is_frozen red_active _rebuild_nearby nearby nearby_count nearest_it nearest_target clear_line spawn_clear attack _resolve_attack _aimed_target _clear_contact _hit _set_it _repair_roles _start_tag_round _update_tag_round player_number opening_goal_available _rule_break _teleport_safe _eliminate_actor on_remote_elimination _check_milestones on_coin on_checkpoint add_combo ring_bell _plan_next_rule _deactivate_rule _activate_rule _update_rules _shuffle_rules _update_props".split()), ()),
        ("power_slot", "LastBellPowerSlot", "Control", None, ()),
        ("crosshair", "LastBellCrosshair", "Control", None, ()),
        ("vignette", "LastBellVignette", "Control", None, ()),
        ("touch_button", "LastBellTouchButton", "Control", None, ()),
        ("stick", "LastBellStick", "Control", None, ()),
    ]
    for spec in specs:
        read_class(*spec)
    from native_presentation import add_classes
    add_classes(read_class)
    CLASSES["schoolyard_navigation"]["methods"]["restore_bake"] = {"args": [("data", "")], "body": [], "static": False, "special": "restore_bake"}
    # Avoid exposing the engine's virtual physics callback as a Variant method.
    CLASSES["game"]["methods"]["simulate_tick"] = CLASSES["game"]["methods"].pop("_physics_process")
    headers, definitions = [], []
    for model in CLASSES.values():
        CURRENT, LOCALS = model, set()
        name = model["name"]
        headers.append(f"class {name} : public {model['base']}, public NativeAccess {{\n GDCLASS({name}, {model['base']});\nprotected:\n static void _bind_methods();\npublic:\n {name}();\n ~{name}() {{ unregister_native(this); }}")
        if model["stem"] == "game":
            headers.append(" Ref<PhysicsRayQueryParameters3D> ray_query;")
        constructor = [f"{name}::{name}() {{", " register_native(this,this);"]
        for field, (typ, value) in model.get("static_fields",{}).items():
            headers.append(f" static V*& p_{field}() {{static V *value=nullptr;return value;}}")
            headers.append(f" static V& s_{field}() {{auto &value=p_{field}();if(!value)value=new V({emit(parse(value))});return *value;}}")
        if model.get("static_fields"):
            release = "".join(f"auto &value_{field}=p_{field}();if(value_{field}){{delete value_{field};value_{field}=nullptr;}}" for field in model["static_fields"])
            headers.append(f" static void clear_static_resources() {{{release}}}")
        for field, (typ, value) in model["fields"].items():
            redraw = "queue_redraw();" if model["stem"] == "icon" and field in ["kind", "color"] else ""
            headers.append(f" {typ} f_{field};\n Variant get_{field}() const {{ return f_{field}; }}\n void set_{field}(Variant value) {{ f_{field} = {cast(typ, 'value')}; {redraw} }}")
            constructor.append(f" f_{field} = {cast(typ, emit(parse(value)))};")
        typed_fields = {"game": {"rules":"STRING","rule_pool":"STRING","actors":"OBJECT","checkpoint_spots":"VECTOR3","spawn_spots":"VECTOR3"}, "actor":{"powers":"STRING","power_levels":"INT","power_cd":"FLOAT"},"match_state":{"scores":"INT","mistakes":"INT","checkpoints":"INT","alive":"BOOL","eliminated_at":"FLOAT","elimination_order":"INT"},"pickups":{"checkpoints":"DICTIONARY","coins":"DICTIONARY"}}
        for field, element in typed_fields.get(model["stem"],{}).items():
            if element == "OBJECT":
                constructor.append(f' {{Array typed;typed.set_typed(Variant::OBJECT,StringName("LastBellActor"),script("res://src/game/actor.gd"));typed.assign(f_{field});f_{field}=typed;}}')
            else:
                constructor.append(f' {{Array typed;typed.set_typed(Variant::{element},StringName(),Variant());typed.assign(f_{field});f_{field}=typed;}}')
        for constant, value in model["constants"].items():
            preload = re.fullmatch(r'preload\("(.+)"\)', value)
            if preload:
                headers.append(f" static V c_{constant}() {{ return script({q(preload[1])}); }}")
            else:
                headers.append(f" static V c_{constant}() {{ static V value = {emit(parse(value))}; return value; }}")
        if model["stem"] == "match_state":
            model["methods"]["standings"] = {"args": [], "body": [], "static": False, "special": "standings"}
        if model["stem"] == "game":
            model["methods"]["native_profile"] = {"args": [], "body": [], "static": False, "special": "profile"}
        for method, info in model["methods"].items():
            CURRENT["static_context"] = info["static"]
            LOCALS = {arg[0] for arg in info["args"]}
            declaration = ", ".join("Variant l_" + arg[0] + (" = " + emit(parse(arg[1])) if arg[1] else "") for arg in info["args"])
            headers.append(f" {'static ' if info['static'] else ''}Variant m_{method}({declaration});")
            signature = ", ".join("Variant l_" + arg[0] for arg in info["args"])
            definitions.append(f"Variant {name}::m_{method}({signature}) {{")
            definitions.append(f' NativeTimer timer("{model["stem"]}.{method}");')
            fast = {"blocky_avatar": {"animate"}, "fx": {"poof"}, "arena_art": {"build","_instance","_flush"}, "minimap": {"terrain_image", "_draw_map"}, "camera_rig": {"_update_actor_visuals"}, "game": {"nearby","_rebuild_nearby","_update_actor","nearest_it","nearest_target","clear_line"},"pickups":{"_refresh_coin_mesh","_update_coins"},"power_system":{"tick"}}
            if info.get("special") == "restore_bake":
                definitions.append("return restore_navigation_bake(this,l_data);")
            elif model["stem"] == "bot_brain" and method == "wish":
                definitions.append("return fast_bot_wish(l_g,l_a,l_delta);")
            elif model["stem"] == "bot_brain" and method == "_choose_goal":
                definitions.append("return fast_bot_goal(l_g,l_a,l_me);")
            elif method in fast.get(model["stem"],set()):
                definitions.append(f"return fast_{model['stem']}_{method}(this" + (", " + ", ".join("l_"+a[0] for a in info["args"]) if info["args"] else "") + ");")
            elif model["stem"] == "schoolyard_navigation" and method == "build":
                definitions.append("return build_navigation_fast(this,l_world);")
            elif model["stem"] == "schoolyard_navigation" and method == "_closest":
                definitions.append("return closest_navigation_fast(this,l_position,l_nav);")
            elif model["stem"] == "schoolyard_navigation" and method == "_build_room":
                definitions.append(" PackedByteArray blocks=lastbell::get(l_world,\"cells\"); f__room.resize(160*160*26); auto out=f__room.ptrw();auto source=blocks.ptr();for(int i=0;i<160*160;++i){int above=4;for(int y=25;y>=0;--y){int at=y*160*160+i;above=source[at]!=0?0:std::min(above+1,4);out[at]=above;}} return V();")
            elif info.get("special") == "profile":
                definitions.append("return profiling_report();")
            elif info.get("special"):
                definitions.append(" std::vector<int64_t> order; for (int64_t i=0;i<f_scores.size();++i) if (bool(f_alive[i])) order.push_back(i);\n std::sort(order.begin(),order.end(),[&](int64_t a,int64_t b){if(int64_t(f_scores[a])!=int64_t(f_scores[b]))return int64_t(f_scores[a])>int64_t(f_scores[b]);if(int64_t(f_mistakes[a])!=int64_t(f_mistakes[b]))return int64_t(f_mistakes[a])<int64_t(f_mistakes[b]);return a<b;});\n Array result; result.set_typed(Variant::INT,StringName(),Variant()); for(auto i:order)result.append(i); for(int64_t i=f_elimination_order.size()-1;i>=0;--i)result.append(f_elimination_order[i]); return result;")
            else:
                try:
                    translated, stop = block(info["body"], 0, 1)
                    if stop != len(info["body"]):
                        raise ValueError("Incomplete method")
                    definitions.extend(" " + statement for statement in translated)
                except Exception as error:
                    raise ValueError(f"{model['stem']}.{method}: {error}") from error
                definitions.append(" return V();")
            definitions.append("}")
        headers.append(" bool native_get(const StringName&,Variant&) const override;\n bool native_set(const StringName&,const Variant&) override;\n bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;\n};")
        constructor.append("}")
        if model["base"] == "RefCounted" and "_init" in model["methods"] and not model["methods"]["_init"]["args"]:
            constructor.insert(-1," m__init();")
        if model["base"] in ["Control", "Node", "Node3D", "CanvasLayer"]:
            for method in ["_draw", "_process", "_ready", "_input", "_unhandled_input", "_exit_tree"]:
                if method in model["methods"]:
                    signature = "double delta" if method == "_process" else "const Ref<InputEvent> &event" if method in ["_input", "_unhandled_input"] else ""
                    argument = "V(delta)" if method == "_process" else "V(event)" if signature else ""
                    headers[-1] = headers[-1][:-3] + f" void {method}({signature}) override {{m_{method}({argument});}}\n}};"
            if "_init" in model["methods"]:
                constructor.insert(-1," m__init();")
        definitions.extend(constructor)
        definitions.append(f"void {name}::_bind_methods() {{")
        CURRENT["static_context"] = True
        for field, (typ, _) in model["fields"].items():
            variant_type = {"int64_t": "INT", "double": "FLOAT", "bool": "BOOL", "String": "STRING", "Array": "ARRAY", "Dictionary": "DICTIONARY", "Vector3": "VECTOR3", "Vector2": "VECTOR2"}.get(typ, "NIL")
            prefix = "_property_" if ("set_" + field) in model["methods"] or ("get_" + field) in model["methods"] else ""
            definitions.append(f' ClassDB::bind_method(D_METHOD("{prefix}get_{field}"), &{name}::get_{field}); ClassDB::bind_method(D_METHOD("{prefix}set_{field}","value"), &{name}::set_{field}); ADD_PROPERTY(PropertyInfo(Variant::{variant_type},"{field}",PROPERTY_HINT_NONE,"",PROPERTY_USAGE_NIL_IS_VARIANT),"{prefix}set_{field}","{prefix}get_{field}");')
        for method, info in model["methods"].items():
            if model["base"] in ["Control", "Node", "Node3D", "CanvasLayer"] and method in ["_draw", "_process", "_ready", "_input", "_unhandled_input", "_exit_tree"]:
                continue
            defaults = [emit(parse(value)) for _, value in info["args"] if value]
            arguments = ",".join([q(method)] + [q(arg[0]) for arg in info["args"]])
            suffix = "".join(", DEFVAL(" + default + ")" for default in defaults)
            binder = f"ClassDB::bind_static_method({q(name)}, " if info["static"] else "ClassDB::bind_method("
            definitions.append(f' {binder}D_METHOD({arguments}), &{name}::m_{method}{suffix});')
            if method == "_init":
                definitions.append(f' ClassDB::bind_method(D_METHOD("native_initialize"), &{name}::m_{method}{suffix});')
        definitions.append("}")
        for verb in ["get", "set", "call"]:
            entries = list(model["methods"] if verb == "call" else model["fields"])
            lookup = "static const std::unordered_map<uint64_t,int> lookup = {" + ",".join(f'{{sn("{entry}").hash(),{i}}}' for i,entry in enumerate(entries)) + "};"
            dispatch = lookup + "\n auto selected=lookup.find(key.hash());if(selected==lookup.end())return false;\n switch(selected->second){"
            if verb == "get":
                definitions.append(f"bool {name}::native_get(const StringName &key,Variant &out) const {{")
                definitions.append(dispatch)
                for i,field in enumerate(entries):
                    definitions.append(f' case {i}:if(key!=sn("{field}"))return false;out=get_{field}();return true;')
            elif verb == "set":
                definitions.append(f"bool {name}::native_set(const StringName &key,const Variant &value) {{")
                definitions.append(dispatch)
                for i,field in enumerate(entries):
                    definitions.append(f' case {i}:if(key!=sn("{field}"))return false;set_{field}(value);return true;')
            else:
                definitions.append(f"bool {name}::native_call(const StringName &key,const std::vector<Variant> &args,Variant &out) {{")
                definitions.append(dispatch)
                for ordinal,(method, info) in enumerate(model["methods"].items()):
                    arguments = []
                    for i, (_, default) in enumerate(info["args"]):
                        arguments.append(f"(args.size()>{i} ? args[{i}] : {emit(parse(default)) if default else 'V()'})")
                    definitions.append(f' case {ordinal}:if(key!=sn("{method}"))return false;out=m_{method}({", ".join(arguments)});return true;')
            definitions.append(" } return false;\n}")
    helpers = r"(?<![:\w])(get|set|index|put|invoke|mutate|builtin|binary|unary|truth|iterate|symbol|script|autoload|array|dictionary|sn)\("
    qualify = lambda text: re.sub(helpers, r"lastbell::\1(", text)
    forward = "class LastBellNavigation;class LastBellSimulation;class LastBellPickups;class LastBellPowerSystem;\nVariant fast_bot_wish(Variant,Variant,Variant);\nVariant fast_bot_goal(Variant,Variant,Variant);\nVariant build_navigation_fast(LastBellNavigation*,Variant);\nVariant closest_navigation_fast(LastBellNavigation*,Variant,Variant);\nVariant restore_navigation_bake(LastBellNavigation*,Variant);\nVariant fast_game_nearest_it(LastBellSimulation*,Variant,Variant);\nVariant fast_game_nearest_target(LastBellSimulation*,Variant);\nVariant fast_game_clear_line(LastBellSimulation*,Variant,Variant,Variant);\nVariant fast_game_nearby(LastBellSimulation*,Variant,Variant);\nVariant fast_game__rebuild_nearby(LastBellSimulation*);\nVariant fast_game__update_actor(LastBellSimulation*,Variant,Variant);\nVariant fast_pickups__update_coins(LastBellPickups*,Variant);\nVariant fast_pickups__refresh_coin_mesh(LastBellPickups*);\nVariant fast_power_system_tick(LastBellPowerSystem*,Variant,Variant);\nclass LastBellArenaArt;Variant fast_arena_art_build(LastBellArenaArt*,Variant,Variant);Variant fast_arena_art__instance(LastBellArenaArt*,Variant,Variant,Variant,Variant,Variant);Variant fast_arena_art__flush(LastBellArenaArt*);\nclass LastBellMinimap;Variant fast_minimap_terrain(Variant,Variant);inline Variant fast_minimap_terrain_image(LastBellMinimap*,Variant w,Variant p){return fast_minimap_terrain(w,p);}\n"
    forward += "class LastBellCameraRig;Variant fast_camera_rig__update_actor_visuals(LastBellCameraRig*);Variant fast_minimap__draw_map(LastBellMinimap*);\n"
    forward += "class LastBellFx;Variant fast_fx_poof(LastBellFx*,Variant,Variant,Variant);\n"
    forward += "class LastBellAvatar;Variant fast_blocky_avatar_animate(LastBellAvatar*,Variant,Variant,Variant,Variant);\n"
    write_generated(OUT / "gameplay.hpp", '#pragma once\n#include "../runtime.hpp"\nnamespace lastbell {\n' + forward + qualify("\n".join(headers)) + "\n}\n")
    write_generated(OUT / "gameplay.cpp", '// Generated by tools/native_codegen.py. Edit native/spec, then regenerate.\n#include "gameplay.hpp"\nnamespace lastbell {\n' + qualify("\n".join(definitions)) + "\n}\n")
    write_generated(OUT / "register.inc", "\n".join(f"ClassDB::register_class<{model['name']}>();" for model in CLASSES.values()))
    write_generated(OUT / "static_cleanup.inc", "\n".join(f"{model['name']}::clear_static_resources();" for model in reversed(list(CLASSES.values())) if model.get("static_fields")))
    print(f"Generated {len(CLASSES)} native classes and {sum(len(m['methods']) for m in CLASSES.values())} gameplay methods")
    api = json.loads((ROOT / "native/extension_api.json").read_text(encoding="utf-8"))
    types = {"bool": "bool", "int": "int64_t", "float": "double", "String": "String", "Variant": "Variant", "Object": "Object*"}
    utilities = []
    for function in api["utility_functions"]:
        if function["name"] not in BUILTINS or function["name"] in ("is_instance_valid", "typeof"):
            continue
        name = function["name"]
        if function.get("is_vararg"):
            arguments = "args.empty()?V():args[0]"
        else:
            arguments = ",".join("static_cast<" + types.get(argument["type"], argument["type"]) + ">(args[" + str(i) + "])" for i, argument in enumerate(function.get("arguments", [])))
        body = f"UtilityFunctions::{name}({arguments})"
        utilities.append(f'if(name_is(name,"{name}")){{' + (f"{body};return V();" if "return_type" not in function else f"return V({body});") + "}")
    write_generated(OUT / "utilities.inc", "\n".join(utilities))
    builtin_types, constants = [], []
    for cls in api["builtin_classes"]:
        name = cls["name"]
        enum = re.sub(r"(?<!^)(?=[A-Z])", "_", name).upper().replace("VECTOR2", "VECTOR2").replace("VECTOR3", "VECTOR3")
        enum = {"VECTOR2I": "VECTOR2I", "VECTOR3I": "VECTOR3I", "VECTOR4I": "VECTOR4I", "RECT2I": "RECT2I", "TRANSFORM3_D": "TRANSFORM3D", "TRANSFORM2_D": "TRANSFORM2D", "A_A_B_B": "AABB", "R_I_D": "RID", "PACKED_VECTOR3_ARRAY": "PACKED_VECTOR3_ARRAY", "PACKED_VECTOR2_ARRAY": "PACKED_VECTOR2_ARRAY"}.get(enum, enum)
        builtin_types.append(f'if(LB_TYPE_IS("{name}"))builtin_type=Variant::{enum};')
        for constant in cls.get("constants", []):
            try:
                value = emit(parse(constant["value"]))
            except ValueError:
                continue
            constants.append(f'if(LB_CLASS_IS("{name}")&&name_is(name,"{constant["name"]}"))return {value};')
    write_generated(OUT / "builtin_types.inc", "\n".join(builtin_types))
    write_generated(OUT / "constants.inc", "\n".join(constants))


if __name__ == "__main__":
    generate()
