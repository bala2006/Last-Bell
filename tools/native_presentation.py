"""Build-time presentation specifications. No interpreter is used by these classes."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LAMBDAS = {}

def extract_lambdas(source):
    closures = {}
    while True:
        matches = list(re.finditer(r'\bfunc\(([^)]*)\)\s*(?:->\s*\w+)?\s*:', source))
        if not matches:
            return source, closures
        match = matches[-1]
        line_start = source.rfind('\n', 0, match.start()) + 1
        indent = len(source[line_start:]) - len(source[line_start:].lstrip('\t'))
        begin = match.end()
        multiline = not source[begin:source.find('\n', begin)].strip()
        end = begin
        depth = 0
        quote = None
        while end < len(source):
            c = source[end]
            if quote:
                if c == quote and source[end-1] != '\\':
                    quote = None
            elif c in '\"\'':
                quote = c
            elif c in '([{':
                depth += 1
            elif c in ')]}':
                if depth == 0:
                    break
                depth -= 1
            elif c == ',' and depth == 0:
                break
            elif c == '\n' and depth == 0:
                if not multiline:
                    break
                next_line = source[end+1:source.find('\n', end+1) if '\n' in source[end+1:] else len(source)]
                if next_line.strip() and len(next_line)-len(next_line.lstrip('\t')) <= indent:
                    break
            end += 1
        text = source[begin:end].strip('\n')
        body = []
        for line in text.splitlines():
            if not line.strip():
                continue
            d = len(line) - len(line.lstrip('\t')) - indent if multiline else 1
            body.append((max(1,d),line.strip(),0))
        name = '__closure_' + str(len(closures))
        parameters = [a.strip().split(':')[0] for a in match[1].split(',') if a.strip()]
        closures[name] = {'args':parameters,'body':body}
        source = source[:match.start()] + name + source[end:]

PORTS = {
    "hud": ("LastBellHud", "CanvasLayer", "ui"),
    "camera_rig": ("LastBellCameraRig", "RefCounted", "game"),
    "blocky_avatar": ("LastBellAvatar", "Node3D", "characters"),
    "sky_environment": ("LastBellSky", "Node3D", "world"),
    "fx": ("LastBellFx", "Node3D", "game"),
    "minimap": ("LastBellMinimap", "Control", "ui"),
    "touch_controls": ("LastBellTouchControls", "CanvasLayer", "ui"),
    "arena_art": ("LastBellArenaArt", "Node3D", "world"),
    "arena_props": ("LastBellArenaProps", "Node3D", "world"),
    "profile_model": ("LastBellProfileModel", "RefCounted", "core"),
    "snapshot": ("LastBellSnapshot", "RefCounted", "net"),
    "room_code": ("LastBellRoomCode", "RefCounted", "net"),
    "ui_kit": ("LastBellUiKit", "RefCounted", "ui"),
    "icon": ("LastBellIcon", "Control", "ui"),
    "item_thumb": ("LastBellItemThumb", "Control", "ui"),
}

def normalize(source):
    # Fold multiline data and shader constants before the statement compiler.
    source = re.sub(r'"""(.*?)"""', lambda m: json.dumps(m[1]), source, flags=re.S)
    source = re.sub(r'^static var ', 'var ', source, flags=re.M)
    source = re.sub(r'^@export var (.*):$', r'var \1', source, flags=re.M)
    source = re.sub(r'^var (.*):$', r'var \1', source, flags=re.M)
    lines = source.splitlines()
    output = []
    i = 0
    while i < len(lines):
        line = lines[i]
        if line.startswith(('const ', 'var ')):
            from native_codegen import TOKEN, clean
            line = clean(line)
            while True:
                tokens = TOKEN.findall(line)
                depth = sum(t in '[({' for t in tokens) - sum(t in '])}' for t in tokens)
                if depth <= 0:
                    break
                i += 1
                line += ' ' + clean(lines[i]).strip()
        output.append(line)
        i += 1
    return '\n'.join(output)

def add_classes(read_class):
    for stem, (name, base, folder) in PORTS.items():
        path = ROOT / 'native/spec' / (stem + '.gd')
        if not path.exists():
            continue
        read_class(stem, name, base)

def prepare():
    for stem, (_, _, folder) in PORTS.items():
        target = ROOT / 'native/spec' / (stem + '.gd')
        if target.exists():
            continue
        source = (ROOT / 'src' / folder / (stem + '.gd')).read_text(encoding='utf-8')
        if stem == 'touch_controls':
            source = re.sub(r'^class TouchButton.*?\tpass', 'const TouchButton = LastBellTouchButton', source, flags=re.M | re.S)
            source = re.sub(r'^class Stick.*?\tpass', 'const Stick = LastBellStick', source, flags=re.M | re.S)
        target.write_text(source, encoding='utf-8')

if __name__ == '__main__':
    import sys
    if '--install' in sys.argv:
        for stem, (name, base, folder) in PORTS.items():
            source = (ROOT / 'native/spec' / (stem + '.gd')).read_text(encoding='utf-8')
            constants = []
            for line in normalize(source).splitlines():
                if not line.startswith('const '):
                    continue
                alias = re.fullmatch(r'const (\w+) = (LastBell\w+)', line)
                constants.append('class ' + alias[1] + ' extends ' + alias[2] + ':\n\tpass' if alias else line)
            lines = ['extends ' + name, '## Logic is compiled from native/spec/' + stem + '.gd.', *constants]
            if stem == 'camera_rig':
                lines += ['', 'func _init(game: Node3D, cam: Camera3D) -> void:', '\tnative_initialize(game, cam)']
            (ROOT / 'src' / folder / (stem + '.gd')).write_text('\n'.join(lines) + '\n', encoding='utf-8')
    else:
        prepare()
