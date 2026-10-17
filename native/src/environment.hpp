#pragma once
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/classes/environment.hpp>
#include <godot_cpp/classes/sky.hpp>
#include <godot_cpp/classes/panorama_sky_material.hpp>
#include <godot_cpp/classes/directional_light3d.hpp>
#include <godot_cpp/classes/world_environment.hpp>
#include <godot_cpp/variant/dictionary.hpp>

namespace lastbell {
using namespace godot;

// Physically based arena lighting: Poly Haven HDRI sky (background, ambient and
// reflections), a sun aligned to the HDRI's sun, AgX tonemapping, and quality tiers
// from SSAO up to SDFGI global illumination, SSR and volumetric fog.
class LastBellSky : public Node3D {
    GDCLASS(LastBellSky, Node3D);

    Ref<Environment> env;
    Ref<Sky> sky;
    Ref<PanoramaSkyMaterial> sky_material;
    DirectionalLight3D *sun = nullptr;
    WorldEnvironment *world_environment = nullptr;
    Dictionary theme;
    double sun_energy = 2.0, sky_energy = 1.0, darkness = 0.0, fog_density = 0.002;

protected:
    static void _bind_methods();

public:
    void build(Dictionary arena_theme);
    void apply_theme(Dictionary arena_theme);
    void apply_quality(Dictionary profile, bool forward_plus);
    void set_mood(double darkness, double delta);

    Ref<Environment> get_env() const { return env; }
    Ref<Sky> get_sky() const { return sky; }
    DirectionalLight3D *get_sun() const { return sun; }
    WorldEnvironment *get_world_environment() const { return world_environment; }
    Dictionary get_theme() const { return theme; }
};
}
