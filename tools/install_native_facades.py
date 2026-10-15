"""Install thin scene adapters after the native library has been built."""
from pathlib import Path
import re
import native_codegen as codegen

ROOT = Path(__file__).resolve().parents[1]


def remove_functions(source, names):
    lines = source.splitlines(keepends=True)
    output = []
    i = 0
    while i < len(lines):
        match = re.match(r"(?:static )?func (\w+)\(", lines[i])
        if match and match[1] in names:
            i += 1
            while i < len(lines) and (lines[i].startswith("\t") or not lines[i].strip()):
                i += 1
        else:
            output.append(lines[i])
            i += 1
    return "".join(output)


def install():
    codegen.generate()
    for stem, model in codegen.CLASSES.items():
        if stem in ["power_slot", "crosshair", "vignette", "touch_button", "stick"]:
            continue
        folder = "world" if stem == "schoolyard_navigation" else "game"
        path = ROOT / "src" / folder / f"{stem}.gd"
        # Preserve the scene-building and presentation functions, then remove
        # state and methods now owned by the native base class.
        source = path.read_text(encoding="utf-8")
        source = re.sub(r"^extends .*", "extends " + model["name"], source, count=1)
        for field in model["fields"]:
            source = re.sub(r"^var " + re.escape(field) + r"\b.*\n", "", source, flags=re.MULTILINE)
        methods = set(model["methods"])
        if stem == "game":
            methods.discard("simulate_tick")
            methods.add("_physics_process")
        source = remove_functions(source, methods)
        if stem == "game":
            source += "\nfunc _physics_process(delta: float) -> void:\n\tsimulate_tick(delta)\n"
        elif stem == "power_system":
            source += "\nfunc _init(game: Node3D) -> void:\n\tg = game\n"
        elif stem in ["actor", "match_state", "schoolyard_navigation", "bot_brain"]:
            # Constants remain available to existing scene/data callers.
            source = "\n".join(line for line in source.splitlines() if line.startswith(("extends ", "const ", "enum ")))+"\n"
        source = source.replace(" := ", " = ")
        path.write_text(source, encoding="utf-8")

    path = ROOT / "src/world/voxel_world.gd"
    source = path.read_text(encoding="utf-8")
    source = source.replace("extends Node3D", "extends LastBellVoxelKernel", 1)
    source = re.sub(r"^var cells.*\n", "", source, flags=re.MULTILINE)
    source = remove_functions(source, {"set_block", "get_block", "fill", "top_surface", "build_mesh", "build_collision", "_layer_rects"})
    source += "\nfunc build_mesh(opaque_mat: Material, glass_mat: Material) -> Node3D:\n\treturn build_native_mesh(opaque_mat, glass_mat, _tile_table, _opaque, _occludes, _face_corners, _face_uvs, _face_ao, tree_logs)\n\nfunc build_collision() -> StaticBody3D:\n\treturn build_native_collision()\n"
    path.write_text(source, encoding="utf-8")

    path = ROOT / "src/ui/widgets.gd"
    path.write_text("extends RefCounted\n\nclass PowerSlot extends LastBellPowerSlot:\n\tpass\n\nclass Crosshair extends LastBellCrosshair:\n\tpass\n\nclass Vignette extends LastBellVignette:\n\tpass\n",encoding="utf-8")
    path = ROOT / "src/ui/touch_controls.gd"
    source = path.read_text(encoding="utf-8")
    for cls, native in [("TouchButton","LastBellTouchButton"),("Stick","LastBellStick")]:
        lines = source.splitlines(keepends=True)
        start = next(i for i,line in enumerate(lines) if line.startswith("class " + cls + " extends"))
        end = start + 1
        while end < len(lines) and (lines[end].startswith("\t") or not lines[end].strip()):
            end += 1
        lines[start:end] = ["class " + cls + " extends " + native + ":\n\tpass\n\n\n"]
        source = "".join(lines)
    path.write_text(source,encoding="utf-8")
    print("Installed native scene adapters")


if __name__ == "__main__":
    install()
