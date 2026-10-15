#include "textures.hpp"
#include <godot_cpp/classes/image_texture.hpp>
#include <godot_cpp/classes/random_number_generator.hpp>
#include <godot_cpp/classes/resource_loader.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>
#include <godot_cpp/classes/geometry_instance3d.hpp>
#include <godot_cpp/classes/mesh_instance3d.hpp>
#include <godot_cpp/classes/multi_mesh_instance3d.hpp>
#include <godot_cpp/classes/multi_mesh.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/classes/base_material3d.hpp>
#include <unordered_set>
#include <algorithm>
#include <cmath>
#include <map>
#include <vector>

namespace lastbell {
using namespace godot;
namespace {
constexpr int TILE = 64, PAD = 8, CELL = TILE + PAD * 2, COLS = 8, ROWS = 6;
constexpr int CRATE_SIDE = 14, CRATE_TOP = 15, CRATE_BOTTOM = 16;
constexpr int XFIRST = 32, XCOUNT = 16;
enum { ASPHALT = 32, LINE_YELLOW, CARPET, DRYWALL, MARBLE, STEEL, BARS, FENCE,
       CONCRETE_GREY, TURF_LIGHT, TURF_DARK, TRACK, SEAT_RED, SEAT_BLUE, LINOLEUM, HAZARD };

// RGBA8 pixel buffer with Image.set_pixel/get_pixel compatible quantisation.
struct Canvas {
    int w = 0, h = 0;
    std::vector<uint8_t> px;
    Canvas() = default;
    Canvas(int width, int height) : w(width), h(height), px(size_t(width) * height * 4, 0) {}
    static uint8_t q(float v) { return uint8_t(std::clamp(v * 255.0f, 0.0f, 255.0f)); }
    void set(int x, int y, const Color &c) {
        uint8_t *p = &px[(size_t(y) * w + x) * 4];
        p[0] = q(c.r); p[1] = q(c.g); p[2] = q(c.b); p[3] = q(c.a);
    }
    const uint8_t *at(int x, int y) const { return &px[(size_t(y) * w + x) * 4]; }
    Ref<Image> image() const {
        PackedByteArray data; data.resize(px.size());
        std::copy(px.begin(), px.end(), data.ptrw());
        return Image::create_from_data(w, h, false, Image::FORMAT_RGBA8, data);
    }
};
struct Extra { Canvas albedo, normal, orm; };

int posmod(int a, int b) { int r = a % b; return r < 0 ? r + b : r; }
Color hex(const char *code) { return Color::html(code); }

std::map<String, Ref<Image>> &images = *new std::map<String, Ref<Image>>();
std::map<String, Ref<Texture2D>> &textures = *new std::map<String, Ref<Texture2D>>();
std::map<int, Extra> &extras = *new std::map<int, Extra>();

std::vector<float> wrap_noise(const Ref<RandomNumberGenerator> &rng, int cells) {
    std::vector<float> lattice(size_t(cells) * cells);
    for (auto &v : lattice) v = rng->randf();
    std::vector<float> out(size_t(TILE) * TILE);
    double step = double(TILE) / cells;
    for (int y = 0; y < TILE; ++y) {
        double gy = y / step; int y0 = int(std::floor(gy)); double ty = gy - y0; ty = ty * ty * (3.0 - 2.0 * ty);
        for (int x = 0; x < TILE; ++x) {
            double gx = x / step; int x0 = int(std::floor(gx)); double tx = gx - x0; tx = tx * tx * (3.0 - 2.0 * tx);
            double a = lattice[posmod(y0, cells) * cells + posmod(x0, cells)];
            double b = lattice[posmod(y0, cells) * cells + posmod(x0 + 1, cells)];
            double c = lattice[posmod(y0 + 1, cells) * cells + posmod(x0, cells)];
            double d = lattice[posmod(y0 + 1, cells) * cells + posmod(x0 + 1, cells)];
            double top = a + (b - a) * tx, bottom = c + (d - c) * tx;
            out[size_t(y) * TILE + x] = float(top + (bottom - top) * ty);
        }
    }
    return out;
}

Extra paint_extra(int index) {
    Ref<RandomNumberGenerator> rng; rng.instantiate();
    rng->set_seed(uint64_t(91000 + index * 7919));
    Extra out{Canvas(TILE, TILE), Canvas(TILE, TILE), Canvas(TILE, TILE)};
    std::vector<float> height(size_t(TILE) * TILE);
    double rough = 0.88, metal = 0.0;
    auto mottle = wrap_noise(rng, 4);
    auto grain = wrap_noise(rng, 16);
    for (int y = 0; y < TILE; ++y) for (int x = 0; x < TILE; ++x) {
        int i = y * TILE + x;
        double m = mottle[i] - 0.5, gr = grain[i] - 0.5, f = rng->randf() - 0.5;
        Color c(0, 0, 0, 1);
        double h = m * 0.03 + gr * 0.03 + f * 0.015;
        switch (index) {
        case ASPHALT: case LINE_YELLOW: {
            c = hex("#3d3f45").lightened(m * 0.2 + gr * 0.25 + f * 0.18);
            if (rng->randf() < 0.06) { c = hex("#7a7770").lerp(hex("#54514c"), rng->randf()); h += 0.03; }
            if (index == LINE_YELLOW) {
                Color paint = hex("#f2c230").darkened(std::abs(m) * 0.3 + f * 0.08);
                bool worn = gr + f * 0.6 > 0.32;
                if (!worn) { c = paint; h += 0.012; }
            }
        } break;
        case CARPET: {
            bool diamond = (std::abs(posmod(x, 16) - 8) + std::abs(posmod(y, 16) - 8)) <= 2;
            c = hex("#4b5a74").lightened(gr * 0.18 + f * 0.22);
            if (diamond) c = hex("#7c8cae").lightened(f * 0.1);
            h = f * 0.03 + gr * 0.02;
        } break;
        case DRYWALL: c = hex("#e9e3d6").lightened(m * 0.06 + f * 0.04); h *= 0.4; rough = 0.82; break;
        case MARBLE: {
            double vein = std::abs(std::sin((x + y * 0.6) * 0.09 + m * 9.0 + gr * 2.0));
            c = hex("#f1efe9").lerp(hex("#9ea3ab"), std::pow(1.0 - vein, 14.0) * 0.8).lightened(f * 0.03);
            h *= 0.15; rough = 0.22;
        } break;
        case STEEL: {
            int lx = posmod(x + posmod(int(std::floor(y / 8.0)), 2) * 4, 8), ly = posmod(y, 8);
            bool bump = std::abs(lx - 4) + std::abs(ly - 4) * 0.4 < 2.2 && (lx - ly) != 0;
            c = hex("#8a9096").lightened(m * 0.15 + f * 0.08);
            if (bump) { c = c.lightened(0.18); h += 0.05; }
            rough = 0.38; metal = 0.75;
        } break;
        case BARS: {
            int bx = posmod(x, 21);
            if (bx <= 4 || y <= 4 || y >= 59) {
                double shade = bx <= 4 ? 1.0 - std::abs(bx - 2.0) * 0.12 : 0.85;
                c = hex("#3a3f47").lightened(shade * 0.25 + f * 0.05); h = 0.06 * shade;
            } else c = Color(0, 0, 0, 0);
            rough = 0.42; metal = 0.7;
        } break;
        case FENCE: {
            bool wire = posmod(x + y, 16) <= 1 || posmod(x - y, 16) <= 1 || y <= 1;
            c = wire ? hex("#b9c0c6").darkened(f * 0.15) : Color(0, 0, 0, 0);
            h = wire ? 0.04 : 0.0; rough = 0.45; metal = 0.6;
        } break;
        case CONCRETE_GREY:
            c = hex("#9ea0a1").lightened(m * 0.14 + gr * 0.08 + f * 0.06);
            if (rng->randf() < 0.01) { c = c.darkened(0.35); h -= 0.04; }
            if (posmod(y, 32) == 0) { c = c.darkened(0.12); h -= 0.03; }
            break;
        case TURF_LIGHT: case TURF_DARK:
            c = (index == TURF_LIGHT ? hex("#5fae3c") : hex("#3f8a30")).lightened(gr * 0.2 + f * 0.25);
            h = f * 0.05; rough = 0.95; break;
        case TRACK:
            c = hex("#b4472f").lightened(m * 0.1 + f * 0.2);
            if (rng->randf() < 0.08) c = c.darkened(0.25);
            h = f * 0.025; rough = 0.92; break;
        case SEAT_RED: case SEAT_BLUE: {
            Color base = index == SEAT_RED ? hex("#d63a32") : hex("#2f66c8");
            bool groove = posmod(y, 32) <= 2 || posmod(x, 32) <= 1;
            double shine = std::clamp(1.0 - std::abs(posmod(y, 32) - 12.0) / 10.0, 0.0, 1.0);
            c = base.lightened(shine * 0.18 + f * 0.04);
            if (groove) { c = base.darkened(0.45); h = -0.04; } else h = shine * 0.03;
            rough = 0.45;
        } break;
        case LINOLEUM: {
            bool check = (int(std::floor(x / 32.0)) + int(std::floor(y / 32.0))) % 2 == 0;
            c = (check ? hex("#e8e4d8") : hex("#5d8f8a")).lightened(m * 0.06 + f * 0.04);
            if (posmod(x, 32) == 0 || posmod(y, 32) == 0) { c = c.darkened(0.2); h -= 0.02; }
            rough = 0.5;
        } break;
        case HAZARD: {
            bool stripe = posmod(x + y, 32) < 16;
            c = (stripe ? hex("#f4c21b") : hex("#26262b")).lightened(f * 0.06).darkened(std::abs(m) * 0.25);
            h *= 0.4; rough = 0.6;
        } break;
        }
        out.albedo.set(x, y, c);
        height[i] = float(h);
    }
    for (int y = 0; y < TILE; ++y) for (int x = 0; x < TILE; ++x) {
        double dx = (height[y * TILE + posmod(x + 1, TILE)] - height[y * TILE + posmod(x - 1, TILE)]) * 5.0;
        double dy = (height[posmod(y + 1, TILE) * TILE + x] - height[posmod(y - 1, TILE) * TILE + x]) * 5.0;
        Vector3 n = Vector3(-dx, dy, 1.0).normalized() * 0.5 + Vector3(0.5, 0.5, 0.5);
        out.normal.set(x, y, Color(n.x, n.y, n.z));
        out.orm.set(x, y, Color(1.0, std::clamp(rough + (mottle[y * TILE + x] - 0.5) * 0.12, 0.1, 1.0), metal));
    }
    return out;
}

const Extra &extra(int index) {
    auto found = extras.find(index);
    if (found == extras.end()) found = extras.emplace(index, paint_extra(index)).first;
    return found->second;
}

const char *CROWN[] = {"1...1...1", "11.111.11", "111111111", "1.1.1.1.1", "111111111"};
bool crown_at(int cx, int cy) { return cy >= 0 && cy < 5 && cx >= 0 && cx < 9 && CROWN[cy][cx] == '1'; }
bool crown_edge(int cx, int cy) {
    if (crown_at(cx, cy)) return false;
    return crown_at(cx + 1, cy) || crown_at(cx - 1, cy) || crown_at(cx, cy + 1) || crown_at(cx, cy - 1);
}

Canvas crate(int index, const String &kind) {
    Canvas image(TILE, TILE);
    Ref<RandomNumberGenerator> rng; rng.instantiate(); rng->set_seed(uint64_t(991 + index));
    double grain[TILE];
    for (double &g : grain) g = rng->randf_range(-0.06, 0.06);
    int mode = kind == "orm" ? 1 : kind == "normal" ? 2 : 0;
    for (int y = 0; y < TILE; ++y) for (int x = 0; x < TILE; ++x) {
        bool frame = x < 6 || y < 6 || x >= TILE - 6 || y >= TILE - 6;
        bool plank_line = (y % 16 == 0) && !frame;
        bool brace = index == CRATE_TOP && std::abs(x - y) < 4 && !frame;
        double height = 0.5;
        Color color = hex("#b98a52").lightened(grain[y] + rng->randf_range(-0.03, 0.03));
        if (plank_line) { color = hex("#6b4a2a"); height = 0.2; }
        if (frame || brace) { color = hex("#7a5230").lightened(grain[x] * 0.6); height = 0.85; }
        if (frame && (x < 2 || y < 2 || x >= TILE - 2 || y >= TILE - 2)) { color = hex("#3e2a18"); height = 0.3; }
        int cx = int(std::floor((x - 14) / 4.0)), cy = int(std::floor((y - 22) / 4.0));
        if (index == CRATE_SIDE) {
            if (crown_at(cx, cy)) { color = hex("#ffc93c").lerp(hex("#ffe27a"), cy <= 1 ? 0.3 : 0.0); height = 0.7; }
            else if (crown_edge(cx, cy)) { color = hex("#5a3a10"); height = 0.6; }
        }
        if (mode == 1) image.set(x, y, Color(1.0, (!crown_at(cx, cy) || index != CRATE_SIDE) ? 0.86 : 0.45, 0.0));
        else if (mode == 2) {
            double dx = 0, dy = 0;
            if (plank_line) dy = 0.35;
            if (frame && (x == 6 || x == TILE - 7)) dx = x == 6 ? 0.4 : -0.4;
            if (frame && (y == 6 || y == TILE - 7)) dy = y == 6 ? 0.4 : -0.4;
            image.set(x, y, Color(0.5 + dx * 0.5, 0.5 + dy * 0.5, 1.0));
        } else image.set(x, y, color.darkened(height > 0.4 ? 0.0 : 0.1));
    }
    return image;
}

void write_tile(Canvas &atlas, int index, const Canvas &tile) {
    int ox = index % COLS * CELL, oy = index / COLS * CELL;
    for (int py = 0; py < CELL; ++py) for (int px = 0; px < CELL; ++px)
        std::copy_n(tile.at(posmod(px - PAD, TILE), posmod(py - PAD, TILE)), 4, &atlas.px[(size_t(oy + py) * atlas.w + ox + px) * 4]);
}

Ref<Image> load_image(const String &path) {
    Ref<Texture2D> texture = ResourceLoader::get_singleton()->load(path);
    if (texture.is_null()) return Ref<Image>();
    Ref<Image> image = texture->get_image();
    if (image->is_compressed()) image->decompress();
    if (image->has_mipmaps()) image->clear_mipmaps();
    image->convert(Image::FORMAT_RGBA8);
    return image;
}
}

Ref<Image> LastBellTextures::atlas_image(const String &kind) {
    auto found = images.find(kind);
    if (found != images.end()) return found->second;
    Canvas atlas(CELL * COLS, CELL * ROWS);
    Ref<Image> source = load_image(String("res://assets/materials/terrain_") + kind + String(".png"));
    if (source.is_valid()) {
        PackedByteArray data = source->get_data();
        int sw = std::min(source->get_width(), atlas.w), sh = std::min(source->get_height(), atlas.h);
        for (int y = 0; y < sh; ++y) std::copy_n(data.ptr() + size_t(y) * source->get_width() * 4, size_t(sw) * 4, &atlas.px[size_t(y) * atlas.w * 4]);
    }
    for (int index : {CRATE_SIDE, CRATE_TOP, CRATE_BOTTOM}) write_tile(atlas, index, crate(index, kind));
    for (int index = XFIRST; index < XFIRST + XCOUNT; ++index) {
        const Extra &tile = extra(index);
        write_tile(atlas, index, kind == "orm" ? tile.orm : kind == "normal" ? tile.normal : tile.albedo);
    }
    Ref<Image> image = atlas.image();
    images[kind] = image;
    return image;
}

Ref<Texture2D> LastBellTextures::atlas(const String &kind) {
    auto found = textures.find(kind);
    if (found != textures.end()) return found->second;
    Ref<Image> image = atlas_image(kind)->duplicate();
    image->generate_mipmaps();
    Ref<Texture2D> texture = ImageTexture::create_from_image(image);
    textures[kind] = texture;
    return texture;
}

Ref<Texture2D> LastBellTextures::tile(int64_t index, const String &kind) {
    String key = kind + String("_") + String::num_int64(index);
    auto found = textures.find(key);
    if (found != textures.end()) return found->second;
    Ref<Image> image = atlas_image(kind)->get_region(Rect2i(Vector2i(int(index % COLS) * CELL + PAD, int(index / COLS) * CELL + PAD), Vector2i(TILE, TILE)));
    image->generate_mipmaps();
    Ref<Texture2D> texture = ImageTexture::create_from_image(image);
    textures[key] = texture;
    return texture;
}

Ref<Texture2D> LastBellTextures::cloth() {
    auto found = textures.find("cloth");
    if (found != textures.end()) return found->second;
    Ref<Image> image = load_image("res://assets/materials/cloth.png");
    image->generate_mipmaps();
    Ref<Texture2D> texture = ImageTexture::create_from_image(image);
    textures["cloth"] = texture;
    return texture;
}

Dictionary LastBellTextures::extra_tile(int64_t index) {
    const Extra &tile = extra(int(index));
    Dictionary result;
    result["albedo"] = tile.albedo.image();
    result["normal"] = tile.normal.image();
    result["orm"] = tile.orm.image();
    return result;
}

Ref<Image> LastBellTextures::paint_crate(int64_t index, const String &kind) { return crate(int(index), kind).image(); }


// Sticker treatment for icon bitmaps: a solid ink outline (alpha dilated by `outline` px)
// and a hard ink drop shadow `shadow` px below, composited under the original artwork.
Ref<Image> LastBellTextures::sticker(const Ref<Image> &source, Color ink, int64_t outline, int64_t shadow) {
    if (source.is_null()) return source;
    Ref<Image> image = source->duplicate();
    image->convert(Image::FORMAT_RGBA8);
    const int w = image->get_width(), h = image->get_height(), r = int(outline), sh = int(shadow);
    PackedByteArray data = image->get_data();
    const uint8_t *src = data.ptr();
    std::vector<float> alpha(size_t(w) * h), grown(size_t(w) * h, 0.0f);
    for (int i = 0; i < w * h; ++i) alpha[i] = src[i * 4 + 3] / 255.0f;
    for (int y = 0; y < h; ++y) for (int x = 0; x < w; ++x) {
        float best = 0;
        for (int dy = -r; dy <= r && best < 1; ++dy) for (int dx = -r; dx <= r; ++dx) {
            int sx = x + dx, sy = y + dy;
            if (sx < 0 || sy < 0 || sx >= w || sy >= h) continue;
            float d = std::sqrt(float(dx * dx + dy * dy)), cover = std::clamp(r + 0.5f - d, 0.0f, 1.0f);
            best = std::max(best, alpha[size_t(sy) * w + sx] * cover);
        }
        grown[size_t(y) * w + x] = best;
    }
    PackedByteArray out; out.resize(data.size());
    uint8_t *dst = out.ptrw();
    for (int y = 0; y < h; ++y) for (int x = 0; x < w; ++x) {
        size_t i = size_t(y) * w + x;
        float sa = (y - sh >= 0) ? grown[size_t(y - sh) * w + x] * 0.55f : 0.0f;
        // Layer: shadow < outline < art (premultiplied "over").
        float oa = grown[i];
        float base_a = oa + sa * (1 - oa);
        float ar = src[i * 4 + 3] / 255.0f;
        float rr = ink.r, gg = ink.g, bb = ink.b;
        float fa = ar + base_a * (1 - ar);
        float cr = (src[i * 4] / 255.0f * ar + rr * base_a * (1 - ar)) / std::max(fa, 1e-4f);
        float cg = (src[i * 4 + 1] / 255.0f * ar + gg * base_a * (1 - ar)) / std::max(fa, 1e-4f);
        float cb = (src[i * 4 + 2] / 255.0f * ar + bb * base_a * (1 - ar)) / std::max(fa, 1e-4f);
        dst[i * 4] = uint8_t(std::clamp(cr, 0.0f, 1.0f) * 255); dst[i * 4 + 1] = uint8_t(std::clamp(cg, 0.0f, 1.0f) * 255);
        dst[i * 4 + 2] = uint8_t(std::clamp(cb, 0.0f, 1.0f) * 255); dst[i * 4 + 3] = uint8_t(std::clamp(fa, 0.0f, 1.0f) * 255);
    }
    return Image::create_from_data(w, h, false, Image::FORMAT_RGBA8, out);
}

namespace {
void toon(const Ref<Material> &material, double amount, std::unordered_set<uint64_t> &seen, int64_t &count) {
    Ref<BaseMaterial3D> base = material;
    if (base.is_null() || !seen.insert(base->get_instance_id()).second || base->has_meta("lb_toon")) return;
    base->set_meta("lb_toon", true);
    if (base->get_shading_mode() == BaseMaterial3D::SHADING_MODE_UNSHADED) return;
    base->set_diffuse_mode(BaseMaterial3D::DIFFUSE_TOON);
    base->set_specular_mode(BaseMaterial3D::SPECULAR_TOON);
    base->set_roughness(std::clamp(base->get_roughness() * (1.0 - amount * 0.25) + amount * 0.2, 0.05, 1.0));
    base->set_feature(BaseMaterial3D::FEATURE_RIM, true); base->set_rim(0.35 * amount); base->set_rim_tint(0.6);
    ++count;
}
void walk(Node *node, double amount, std::unordered_set<uint64_t> &seen, int64_t &count) {
    if (auto geometry = Object::cast_to<GeometryInstance3D>(node)) {
        toon(geometry->get_material_override(), amount, seen, count);
        Ref<Mesh> mesh;
        if (auto instance = Object::cast_to<MeshInstance3D>(node)) {
            mesh = instance->get_mesh();
            for (int i = 0; i < instance->get_surface_override_material_count(); ++i) toon(instance->get_surface_override_material(i), amount, seen, count);
        } else if (auto multi = Object::cast_to<MultiMeshInstance3D>(node)) {
            if (multi->get_multimesh().is_valid()) mesh = multi->get_multimesh()->get_mesh();
        }
        if (mesh.is_valid()) for (int i = 0; i < mesh->get_surface_count(); ++i) toon(mesh->surface_get_material(i), amount, seen, count);
    }
    for (int i = 0; i < node->get_child_count(); ++i) walk(node->get_child(i), amount, seen, count);
}
}

// Converts every lit BaseMaterial3D under `root` to toon diffuse/specular with a soft rim,
// giving the whole scene one consistent cel-shaded look. Returns materials converted.
int64_t LastBellTextures::stylize(Node *root, double amount) {
    if (!root) return 0;
    std::unordered_set<uint64_t> seen; int64_t count = 0;
    walk(root, amount, seen, count);
    return count;
}

namespace {
struct IconShape { int t; Vector2 c, a, b; double r = 0, w = 0, a0 = 0, a1 = 0; std::vector<Vector2> p; Color col; };
bool point_in_poly(const std::vector<Vector2> &poly, Vector2 q) {
    bool inside = false;
    for (size_t i = 0, j = poly.size() - 1; i < poly.size(); j = i++) {
        const Vector2 &a = poly[i], &b = poly[j];
        if ((a.y > q.y) != (b.y > q.y) && q.x < (b.x - a.x) * (q.y - a.y) / (b.y - a.y) + a.x) inside = !inside;
    }
    return inside;
}
bool inside_shape(const IconShape &s, Vector2 q) {
    switch (s.t) {
    case 0: return point_in_poly(s.p, q);
    case 1: return q.distance_to(s.c) <= s.r;
    case 2: { double d = q.distance_to(s.c); return d <= s.r && d >= s.r - s.w; }
    case 3: {
        double d = q.distance_to(s.c); if (d > s.r || d < s.r - s.w) return false;
        double span = Math::fposmod(s.a1 - s.a0, Math::TAU), a = Math::fposmod((q - s.c).angle() - s.a0, Math::TAU);
        return a <= span || Math::is_equal_approx(s.a1 - s.a0, Math::TAU);
    }
    case 4: {
        Vector2 ab = s.b - s.a; double t = std::clamp((q - s.a).dot(ab) / std::max(double(ab.length_squared()), 1e-5), 0.0, 1.0);
        return q.distance_to(s.a + ab * t) <= s.w * 0.5;
    }
    }
    return false;
}
}

// Same sampling as icon.gd texture(): 2x2 supersampling, inset so the sticker outline fits.
Ref<Image> LastBellTextures::raster_icon(const Array &shapes, int64_t px, Color tint) {
    std::vector<IconShape> list;
    for (int i = 0; i < shapes.size(); ++i) {
        Dictionary d = shapes[i]; String t = d.get("t", "");
        IconShape s; s.t = t == "poly" ? 0 : t == "circle" ? 1 : t == "ring" ? 2 : t == "arc" ? 3 : 4;
        if (s.t == 0) { PackedVector2Array pts = d["p"]; for (int k = 0; k < pts.size(); ++k) s.p.push_back(pts[k]); }
        s.c = d.get("c", Vector2()); s.r = d.get("r", 0.0); s.w = d.get("w", 0.0); s.a0 = d.get("a0", 0.0); s.a1 = d.get("a1", 0.0);
        s.a = d.get("a", Vector2()); s.b = d.get("b", Vector2());
        if (d.has("col")) { Color fixed = d["col"]; s.col = Color(fixed.r, fixed.g, fixed.b, fixed.a * tint.a); }
        else { double shade = d.get("shade", 1.0); s.col = Color(tint.r * shade, tint.g * shade, tint.b * shade, tint.a * double(d.get("alpha", 1.0))); }
        list.push_back(s);
    }
    Canvas out{int(px), int(px)};
    for (int y = 0; y < px; ++y) for (int x = 0; x < px; ++x) {
        Color acc(0, 0, 0, 0);
        for (int sy = 0; sy < 2; ++sy) for (int sx = 0; sx < 2; ++sx) {
            Vector2 q = (Vector2((x + 0.25 + sx * 0.5) / px, (y + 0.25 + sy * 0.5) / px) - Vector2(0.09, 0.06)) / 0.82;
            Color sample(0, 0, 0, 0);
            for (const auto &s : list) if (inside_shape(s, q)) sample = sample.blend(s.col);
            acc += sample * 0.25;
        }
        out.set(x, y, acc);
    }
    return out.image();
}

Ref<Image> LastBellTextures::paint_banner(Color field, Color crown) {
    static const char *shape[9] = {"1.......1.......1", "11.....111.....11", "111...11111...111", "1111.1111111.1111",
        "11111111111111111", "11111111111111111", "11111111111111111", ".................", "11111111111111111"};
    Canvas out(128, 160);
    for (int y = 0; y < 160; ++y) for (int x = 0; x < 128; ++x) {
        Color c = field.lightened(0.04 * std::sin(y * 0.2));
        if (y < 8 || y > 148) c = crown.darkened(0.15);
        int cx = int(std::floor((x - 13) / 6.0)), cy = int(std::floor((y - 44) / 7.0));
        if (cy >= 0 && cy < 9 && cx >= 0 && cx < 17 && shape[cy][cx] == '1') c = crown.lerp(Color(1, 1, 1), cy < 3 ? 0.15 : 0.0);
        if (y > 140 && posmod(x, 32) < 16 && y > 148 + std::abs(posmod(x, 32) - 8)) c = Color(0, 0, 0, 0);
        out.set(x, y, c);
    }
    Ref<Image> image = out.image();
    image->generate_mipmaps();
    return image;
}

void LastBellTextures::clear_cache() { images.clear(); textures.clear(); extras.clear(); }

void LastBellTextures::_bind_methods() {
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("atlas", "kind"), &LastBellTextures::atlas);
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("tile", "index", "kind"), &LastBellTextures::tile, DEFVAL("albedo"));
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("cloth"), &LastBellTextures::cloth);
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("atlas_image", "kind"), &LastBellTextures::atlas_image);
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("extra_tile", "index"), &LastBellTextures::extra_tile);
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("paint_crate", "index", "kind"), &LastBellTextures::paint_crate);
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("clear_cache"), &LastBellTextures::clear_cache);
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("sticker", "image", "ink", "outline", "shadow"), &LastBellTextures::sticker, DEFVAL(3), DEFVAL(3));
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("stylize", "root", "amount"), &LastBellTextures::stylize, DEFVAL(1.0));
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("raster_icon", "shapes", "px", "tint"), &LastBellTextures::raster_icon);
    ClassDB::bind_static_method("LastBellTextures", D_METHOD("paint_banner", "field", "crown"), &LastBellTextures::paint_banner);
}
}
