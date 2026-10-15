#pragma once
#include <godot_cpp/godot.hpp>
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/control.hpp>
#include <godot_cpp/classes/input_event.hpp>
#include <godot_cpp/classes/canvas_layer.hpp>
#include <godot_cpp/classes/physics_ray_query_parameters3d.hpp>
#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/scene_tree.hpp>
#include <godot_cpp/classes/window.hpp>
#include <godot_cpp/classes/script.hpp>
#include <godot_cpp/classes/resource_loader.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <cmath>
#include <vector>
#include <unordered_map>
#include <string>
#include <functional>
#include <godot_cpp/core/math.hpp>

namespace lastbell {
using namespace godot;
using V = Variant;
struct NativeAccess {
    virtual ~NativeAccess() = default;
    virtual bool native_get(const StringName&,Variant&) const = 0;
    virtual bool native_set(const StringName&,const Variant&) = 0;
    virtual bool native_call(const StringName&,const std::vector<Variant>&,Variant&) = 0;
};
void register_native(Object*,NativeAccess*);
void unregister_native(Object*);
const StringName &sn(const char*);
V script(const char*);
V symbol(const char*);
V autoload(const void*,const char*);
V array(std::initializer_list<V>);
V dictionary(std::initializer_list<std::pair<V,V>>);
V get(V,const char*);
V set(V,const char*,V);
V index(V,V);
V put(V,V,V);
V invoke(V,const char*,std::initializer_list<V>);
V mutate(V,const char*,std::initializer_list<V>);
V builtin(const char*,std::initializer_list<V>);
V binary(const char*,V,V);
V unary(const char*,V);
V make_callable(Object*,std::function<V(const std::vector<V>&)>);
inline bool truth(const V &value) { return value.booleanize(); }
struct NativeTimer {
    const char *name;
    uint64_t started;
    NativeTimer(const char*);
    ~NativeTimer();
};
Variant profiling_report();
void clear_native_caches();
struct Iteration {
    V container;
    struct Iterator {
        V *container;
        V state;
        bool done;
        bool operator!=(const Iterator &other) const {return done!=other.done;}
        V operator*() const {bool valid;return container->iter_get(state,valid);}
        Iterator &operator++() {bool valid;done=!container->iter_next(state,valid);return *this;}
    };
    Iterator begin() {V state;bool valid;bool ready=container.iter_init(state,valid);return {&container,state,!ready};}
    Iterator end() {return {&container,V(),true};}
};
inline Iteration iterate(V value) {return {value};}
}
