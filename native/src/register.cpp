#include "generated/gameplay.hpp"
#include "voxel_kernel.hpp"
#include "audio.hpp"
#include "textures.hpp"
#include "mesh_kit.hpp"
#include "human.hpp"
#include "environment.hpp"
using namespace godot;
using namespace lastbell;
void initialize_lastbell(ModuleInitializationLevel level) {
    if(level!=MODULE_INITIALIZATION_LEVEL_SCENE)return;
    ClassDB::register_class<LastBellAudio>();
    #include "generated/register.inc"
    ClassDB::register_class<LastBellVoxelKernel>();
    ClassDB::register_class<LastBellTextures>();
    ClassDB::register_class<LastBellMeshKit>();
    ClassDB::register_class<LastBellHuman>();
    ClassDB::register_class<LastBellSky>();
}
void terminate_lastbell(ModuleInitializationLevel level) {
    if(level!=MODULE_INITIALIZATION_LEVEL_SCENE)return;
    #include "generated/static_cleanup.inc"
    LastBellTextures::clear_cache();
    clear_native_caches();
}
extern "C" {
GDExtensionBool GDE_EXPORT lastbell_library_init(GDExtensionInterfaceGetProcAddress get_proc,GDExtensionClassLibraryPtr library,GDExtensionInitialization *initialization) {
    GDExtensionBinding::InitObject init(get_proc,library,initialization);
    init.register_initializer(initialize_lastbell);
    init.register_terminator(terminate_lastbell);
    init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return init.init();
}
}
