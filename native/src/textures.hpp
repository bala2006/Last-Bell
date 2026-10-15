#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/image.hpp>
#include <godot_cpp/classes/texture2d.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/classes/node.hpp>

namespace lastbell {
// Native replacement for the per-pixel painting in material_library.gd and extra_tiles.gd.
// Output is bit-identical in layout to the GDScript version (same RNG sequence, same
// RGBA8 quantisation), but works on raw byte buffers instead of Image.set_pixel calls.
class LastBellTextures : public godot::RefCounted {
    GDCLASS(LastBellTextures, godot::RefCounted);
protected:
    static void _bind_methods();
public:
    static godot::Ref<godot::Texture2D> atlas(const godot::String &kind);
    static godot::Ref<godot::Texture2D> tile(int64_t index, const godot::String &kind);
    static godot::Ref<godot::Texture2D> cloth();
    static godot::Ref<godot::Image> atlas_image(const godot::String &kind);
    static godot::Dictionary extra_tile(int64_t index);
    static godot::Ref<godot::Image> paint_crate(int64_t index, const godot::String &kind);
    static void clear_cache();
    static godot::Ref<godot::Image> sticker(const godot::Ref<godot::Image> &image, godot::Color ink, int64_t outline, int64_t shadow);
    static int64_t stylize(godot::Node *root, double toon);
    static godot::Ref<godot::Image> raster_icon(const godot::Array &shapes, int64_t px, godot::Color tint);
    static godot::Ref<godot::Image> paint_banner(godot::Color field, godot::Color crown);
};
}
