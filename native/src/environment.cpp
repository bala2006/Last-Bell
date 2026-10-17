#include "environment.hpp"
#include <godot_cpp/classes/file_access.hpp>
#include <godot_cpp/classes/json.hpp>
#include <godot_cpp/classes/resource_loader.hpp>
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/classes/texture2d.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>

namespace lastbell {
namespace {
Dictionary suns() {
    static Dictionary cached;
    if (cached.is_empty()) {
        Variant parsed = JSON::parse_string(FileAccess::get_file_as_string("res://assets/game/sky/suns.json"));
        if (parsed.get_type() == Variant::DICTIONARY) cached = parsed;
    }
    return cached;
}
double number(const Dictionary &d, const char *key, double fallback) {
    Variant v = d.get(key, fallback);
    return v.get_type() == Variant::FLOAT || v.get_type() == Variant::INT ? double(v) : fallback;
}
}

void LastBellSky::_bind_methods() {
    ClassDB::bind_method(D_METHOD("build", "theme"), &LastBellSky::build, DEFVAL(Dictionary()));
    ClassDB::bind_method(D_METHOD("apply_theme", "theme"), &LastBellSky::apply_theme);
    ClassDB::bind_method(D_METHOD("apply_quality", "profile", "forward_plus"), &LastBellSky::apply_quality);
    ClassDB::bind_method(D_METHOD("set_mood", "darkness", "delta"), &LastBellSky::set_mood);
    ClassDB::bind_method(D_METHOD("get_env"), &LastBellSky::get_env);
    ClassDB::bind_method(D_METHOD("get_sky"), &LastBellSky::get_sky);
    ClassDB::bind_method(D_METHOD("get_sun"), &LastBellSky::get_sun);
    ClassDB::bind_method(D_METHOD("get_world_environment"), &LastBellSky::get_world_environment);
    ClassDB::bind_method(D_METHOD("get_theme"), &LastBellSky::get_theme);
    ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "env", PROPERTY_HINT_RESOURCE_TYPE, "Environment", PROPERTY_USAGE_NONE), "", "get_env");
    ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "sky", PROPERTY_HINT_RESOURCE_TYPE, "Sky", PROPERTY_USAGE_NONE), "", "get_sky");
    ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "sun", PROPERTY_HINT_NODE_TYPE, "DirectionalLight3D", PROPERTY_USAGE_NONE), "", "get_sun");
    ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "world_environment", PROPERTY_HINT_NODE_TYPE, "WorldEnvironment", PROPERTY_USAGE_NONE), "", "get_world_environment");
    ADD_PROPERTY(PropertyInfo(Variant::DICTIONARY, "theme", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NONE), "", "get_theme");
}

void LastBellSky::build(Dictionary arena_theme) {
    set_name("SkyEnvironment");
    env.instantiate();
    sky.instantiate();
    sky_material.instantiate();
    sky->set_material(sky_material);
    sky->set_process_mode(Sky::PROCESS_MODE_QUALITY);
    sky->set_radiance_size(Sky::RADIANCE_SIZE_256);
    env->set_background(Environment::BG_SKY);
    env->set_sky(sky);
    env->set_ambient_source(Environment::AMBIENT_SOURCE_SKY);
    env->set_ambient_light_sky_contribution(1.0);
    env->set_reflection_source(Environment::REFLECTION_SOURCE_SKY);
    env->set_tonemapper(Environment::TONE_MAPPER_AGX);
    env->set_tonemap_white(16.0);
    env->set_glow_enabled(true);
    env->set_glow_intensity(0.35);
    env->set_glow_strength(1.0);
    env->set_glow_bloom(0.02);
    env->set_glow_hdr_bleed_threshold(1.1);
    env->set_glow_blend_mode(Environment::GLOW_BLEND_MODE_SCREEN);
    env->set_ssao_radius(1.4);
    env->set_ssao_intensity(1.6);
    env->set_ssao_power(1.4);
    env->set_ssao_detail(0.6);
    env->set_ssao_direct_light_affect(0.12);
    env->set_ssil_radius(6.0);
    env->set_ssil_intensity(0.9);
    env->set_ssr_max_steps(64);
    env->set_ssr_fade_in(0.12);
    env->set_ssr_fade_out(2.5);
    env->set_ssr_depth_tolerance(0.25);
    env->set_sdfgi_use_occlusion(true);
    env->set_sdfgi_cascades(4);
    env->set_sdfgi_min_cell_size(0.2);
    env->set_sdfgi_energy(1.0);
    env->set_sdfgi_bounce_feedback(0.5);
    env->set_volumetric_fog_density(0.0025);
    env->set_volumetric_fog_anisotropy(0.6);
    env->set_volumetric_fog_length(64.0);
    env->set_volumetric_fog_detail_spread(2.0);
    env->set_volumetric_fog_gi_inject(0.6);
    env->set_volumetric_fog_ambient_inject(0.15);
    env->set_volumetric_fog_sky_affect(0.0);
    env->set_fog_enabled(true);
    env->set_fog_mode(Environment::FOG_MODE_EXPONENTIAL);
    env->set_fog_aerial_perspective(0.5);
    env->set_fog_sky_affect(0.0);
    env->set_fog_sun_scatter(0.15);
    env->set_adjustment_enabled(true);
    env->set_adjustment_saturation(1.06);
    env->set_adjustment_contrast(1.03);
    world_environment = memnew(WorldEnvironment);
    world_environment->set_name("WorldEnvironment");
    world_environment->set_environment(env);
    add_child(world_environment);
    sun = memnew(DirectionalLight3D);
    sun->set_name("Sun");
    sun->set_param(Light3D::PARAM_SIZE, 0.6); // Angular diameter in degrees: soft PCSS penumbrae.
    sun->set_shadow(true);
    sun->set_param(Light3D::PARAM_SHADOW_BIAS, 0.03);
    sun->set_param(Light3D::PARAM_SHADOW_NORMAL_BIAS, 0.9);
    sun->set_param(Light3D::PARAM_SHADOW_BLUR, 1.0);
    sun->set_param(Light3D::PARAM_VOLUMETRIC_FOG_ENERGY, 1.0);
    sun->set_shadow_mode(DirectionalLight3D::SHADOW_PARALLEL_4_SPLITS);
    sun->set_blend_splits(true);
    sun->set_param(Light3D::PARAM_SHADOW_MAX_DISTANCE, 100.0);
    sun->set_param(Light3D::PARAM_SHADOW_FADE_START, 0.85);
    sun->set_sky_mode(DirectionalLight3D::SKY_MODE_LIGHT_ONLY);
    add_child(sun);
    apply_theme(arena_theme);
}

void LastBellSky::apply_theme(Dictionary arena_theme) {
    theme = arena_theme;
    const String hdri = theme.get("hdri", "kloofendal_48d_partly_cloudy_puresky");
    Ref<Texture2D> panorama = ResourceLoader::get_singleton()->load("res://assets/game/sky/" + hdri + String(".hdr"));
    sky_material->set_panorama(panorama);
    sky_energy = number(theme, "sky_energy", 1.0);
    sky_material->set_energy_multiplier(sky_energy);
    Dictionary info = suns().get(hdri, Dictionary());
    Array direction = info.get("direction", Array());
    Vector3 to_sun(0.4, 0.75, -0.55);
    if (direction.size() == 3) to_sun = Vector3(direction[0], direction[1], direction[2]);
    to_sun.y = std::max(double(to_sun.y), number(theme, "min_sun_height", 0.18));
    to_sun.normalize();
    const Vector3 up = std::abs(to_sun.y) > 0.98 ? Vector3(0, 0, 1) : Vector3(0, 1, 0);
    sun->set_basis(Basis::looking_at(-to_sun, up));
    sun->set_color(Color::html(String(info.get("color", theme.get("sun_color", "#ffe2bf")))).lerp(Color(1, 1, 1), number(theme, "sun_whiten", 0.35)));
    sun_energy = number(theme, "sun_energy", 2.0);
    sun->set_param(Light3D::PARAM_ENERGY, sun_energy);
    env->set_tonemap_exposure(number(theme, "exposure", 1.0));
    fog_density = number(theme, "fog_density", 0.0018);
    env->set_fog_density(fog_density);
    env->set_fog_light_color(Color::html(String(theme.get("fog", "#c9d7e6"))));
    env->set_volumetric_fog_albedo(Color::html(String(theme.get("fog", "#c9d7e6"))));
    darkness = 0.0;
}

void LastBellSky::apply_quality(Dictionary profile, bool forward_plus) {
    const int level = int(number(profile, "level", 2));
    const bool shadows = bool(profile.get("shadows", true));
    sun->set_shadow(shadows);
    sun->set_param(Light3D::PARAM_SHADOW_MAX_DISTANCE, std::max(30.0, number(profile, "shadow_distance", 90.0)));
    sun->set_shadow_mode(level >= 1 ? DirectionalLight3D::SHADOW_PARALLEL_4_SPLITS : DirectionalLight3D::SHADOW_PARALLEL_2_SPLITS);
    RenderingServer *rs = RenderingServer::get_singleton();
    rs->directional_shadow_atlas_set_size(level >= 3 ? 8192 : (level >= 1 ? 4096 : 2048), true);
    rs->directional_soft_shadow_filter_set_quality(level >= 3 ? RenderingServer::SHADOW_QUALITY_SOFT_ULTRA : (level == 2 ? RenderingServer::SHADOW_QUALITY_SOFT_HIGH : (level == 1 ? RenderingServer::SHADOW_QUALITY_SOFT_MEDIUM : RenderingServer::SHADOW_QUALITY_SOFT_LOW)));
    rs->positional_soft_shadow_filter_set_quality(level >= 2 ? RenderingServer::SHADOW_QUALITY_SOFT_HIGH : RenderingServer::SHADOW_QUALITY_SOFT_LOW);
    env->set_ssao_enabled(forward_plus && bool(profile.get("ssao", false)));
    env->set_ssil_enabled(forward_plus && bool(profile.get("ssil", false)));
    env->set_ssr_enabled(forward_plus && bool(profile.get("ssr", false)));
    env->set_sdfgi_enabled(forward_plus && bool(profile.get("sdfgi", false)));
    env->set_volumetric_fog_enabled(forward_plus && bool(profile.get("volumetric", false)));
    env->set_glow_enabled(bool(profile.get("glow", true)));
    sky->set_radiance_size(level >= 3 ? Sky::RADIANCE_SIZE_512 : Sky::RADIANCE_SIZE_256);
    rs->environment_set_ssao_quality(level >= 3 ? RenderingServer::ENV_SSAO_QUALITY_ULTRA : (level == 2 ? RenderingServer::ENV_SSAO_QUALITY_HIGH : RenderingServer::ENV_SSAO_QUALITY_MEDIUM), true, 0.5, 2, 50, 300);
    rs->environment_set_ssil_quality(level >= 3 ? RenderingServer::ENV_SSIL_QUALITY_HIGH : RenderingServer::ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50, 300);
    rs->environment_set_sdfgi_ray_count(level >= 3 ? RenderingServer::ENV_SDFGI_RAY_COUNT_64 : RenderingServer::ENV_SDFGI_RAY_COUNT_32);
    rs->environment_set_volumetric_fog_volume_size(level >= 3 ? 128 : 64, 64);
}

void LastBellSky::set_mood(double target, double delta) {
    darkness += (target - darkness) * std::min(1.0, delta * 3.0);
    sun->set_param(Light3D::PARAM_ENERGY, sun_energy * (1.0 - 0.9 * darkness));
    sky_material->set_energy_multiplier(sky_energy * (1.0 - 0.85 * darkness));
    env->set_adjustment_saturation(1.06 - 0.3 * darkness);
}
}
