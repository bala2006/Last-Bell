#include "runtime.hpp"
#include <godot_cpp/classes/class_db_singleton.hpp>
#include <godot_cpp/classes/input.hpp>
#include <godot_cpp/classes/os.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/classes/character_body3d.hpp>
#include <godot_cpp/classes/random_number_generator.hpp>
#include <godot_cpp/classes/a_star3d.hpp>
#include <godot_cpp/classes/capsule_shape3d.hpp>
#include <godot_cpp/classes/physics_shape_query_parameters3d.hpp>
#include <chrono>
#include <cstring>
#include <godot_cpp/variant/callable_custom.hpp>

namespace lastbell {
// Literal name comparison: avoids building a Godot String (and its heap allocation)
// for every "is this builtin called X" check in the generated dispatch chains.
static inline bool name_is(const char *a,const char *b){return std::strcmp(a,b)==0;}
class NativeClosure : public CallableCustom {
    ObjectID owner;
    std::function<V(const std::vector<V>&)> function;
public:
    NativeClosure(Object *object,std::function<V(const std::vector<V>&)> fn):owner(object?object->get_instance_id():0),function(std::move(fn)){}
    ObjectID get_object() const override { return owner; }
    uint32_t hash() const override {return uint64_t(this);}
    String get_as_text() const override {return "LastBell native callback";}
    CompareEqualFunc get_compare_equal_func() const override {return nullptr;}
    CompareLessFunc get_compare_less_func() const override {return nullptr;}
    bool is_valid() const override {return owner.is_null()||ObjectDB::get_instance(owner)!=nullptr;}
    void call(const Variant **args,int count,Variant &result,GDExtensionCallError &error) const override {
        error.error=GDEXTENSION_CALL_OK;
        if(!is_valid()){error.error=GDEXTENSION_CALL_ERROR_INSTANCE_IS_NULL;return;}
        std::vector<V> values; values.reserve(count);
        for(int i=0;i<count;++i)values.push_back(*args[i]);
        result=function(values);
    }
};
V make_callable(Object *object,std::function<V(const std::vector<V>&)> function) {return Callable(memnew(NativeClosure(object,std::move(function))));}
struct ProfileEntry {uint64_t calls=0,nanos=0;};
static std::unordered_map<std::string,ProfileEntry> profile_entries;
NativeTimer::NativeTimer(const char *label):name(label),started(0){
    static bool enabled=OS::get_singleton()->get_cmdline_user_args().has("--benchmark");
    if(enabled) started=std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
}
NativeTimer::~NativeTimer(){if(!started)return;auto &entry=profile_entries[name];++entry.calls;entry.nanos+=std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now().time_since_epoch()).count()-started;}
Variant profiling_report(){Dictionary result;for(auto &pair:profile_entries){Dictionary row;row["calls"]=int64_t(pair.second.calls);row["total_ms"]=pair.second.nanos/1000000.0;row["average_us"]=pair.second.nanos/double(pair.second.calls)/1000.0;result[String(pair.first.c_str())]=row;}return result;}
static std::unordered_map<Object*,NativeAccess*> native_objects;
static std::unordered_map<std::string,Variant> script_cache;
static std::unordered_map<Object*,Dictionary> constant_cache;
void clear_native_caches(){constant_cache.clear();script_cache.clear();}
void register_native(Object *object,NativeAccess *access) {native_objects[object]=access;}
void unregister_native(Object *object) {native_objects.erase(object);}
static NativeAccess *native(Object *object) {auto found=native_objects.find(object);return found==native_objects.end()?nullptr:found->second;}
const StringName &sn(const char *text) {
    // Every call site passes a stable string literal, so the cache can be keyed on the
    // pointer itself. This keeps the lookup allocation free and skips hashing the text,
    // which matters because property access goes through here on every actor update.
    static std::unordered_map<const char*,StringName> names;
    auto found=names.find(text);
    if(found==names.end())found=names.emplace(text,StringName(text)).first;
    return found->second;
}
V script(const char *path) {auto found=script_cache.find(path);if(found==script_cache.end())found=script_cache.emplace(path,ResourceLoader::get_singleton()->load(path)).first;return found->second;}
V symbol(const char *name) {
    // Typed access registers each binding under its canonical class name for
    // shutdown. Engine.get_singleton() alone leaves bindings alive after unload.
    if(name_is(name,"Time"))return Time::get_singleton();
    if(name_is(name,"Input"))return Input::get_singleton();
    if(name_is(name,"OS"))return OS::get_singleton();
    if(name_is(name,"Engine"))return Engine::get_singleton();
    if(name_is(name,"ResourceLoader"))return ResourceLoader::get_singleton();
    if(name_is(name,"ClassDB"))return ClassDBSingleton::get_singleton();
    if(Engine::get_singleton()->has_singleton(name))return Engine::get_singleton()->get_singleton(name);
    return String("@class:")+name;
}
V autoload(const void*,const char *name) {
    auto tree=Object::cast_to<SceneTree>(Engine::get_singleton()->get_main_loop());
    return tree?V(tree->get_root()->get_node_or_null(NodePath(String("/root/")+name))):V();
}
V array(std::initializer_list<V> values) {Array result;for(const auto &value:values)result.append(value);return result;}
V dictionary(std::initializer_list<std::pair<V,V>> values) {Dictionary result;for(const auto &pair:values)result[pair.first]=pair.second;return result;}
V get(V subject,const char *name) {
    const StringName &key=sn(name);
    if(subject.get_type()==Variant::OBJECT) {
        Object *object=subject;
        if(!object)return V();
        V result;
        if(auto access=native(object);access&&access->native_get(key,result))return result;
        if(auto node=Object::cast_to<Node3D>(object)) {
            if(key==sn("global_position"))return node->get_global_position();
            if(key==sn("position"))return node->get_position();
            if(key==sn("rotation"))return node->get_rotation();
            if(key==sn("visible"))return node->is_visible();
        }
        if(auto body=Object::cast_to<CharacterBody3D>(object);body&&key==sn("velocity"))return body->get_velocity();
        if(auto source=Object::cast_to<Script>(object)) {
            auto found=constant_cache.find(object);if(found==constant_cache.end())found=constant_cache.emplace(object,source->get_script_constant_map()).first;
            Dictionary constants=found->second;
            if(constants.has(name))return constants[name];
        }
        Variant source=object->get_script();
        if(source.get_type()==Variant::OBJECT) {
            if(auto source_script=Object::cast_to<Script>((Object*)source)) {
                auto found=constant_cache.find(source_script);
                if(found==constant_cache.end())found=constant_cache.emplace(source_script,source_script->get_script_constant_map()).first;
                Dictionary constants=found->second;
                if(constants.has(name))return constants[name];
            }
        }
        if(object->has_signal(key))return Signal(object,key);
        if(object->has_method(key))return Callable(object,key);
        V property=object->get(key);
        if(property.get_type()==Variant::NIL&&ClassDBSingleton::get_singleton()->class_has_integer_constant(object->get_class(),name))
            return ClassDBSingleton::get_singleton()->class_get_integer_constant(object->get_class(),name);
        return property;
    }
    if(subject.get_type()==Variant::STRING && String(subject).begins_with("@class:")) {
        String type=String(subject).substr(7);
        CharString type_utf8=type.utf8();
        const char *class_name=type_utf8.get_data();
        #define LB_CLASS_IS(x) name_is(class_name,x)
        #include "generated/constants.inc"
        #undef LB_CLASS_IS
        if(ClassDBSingleton::get_singleton()->class_has_integer_constant(type,name))return ClassDBSingleton::get_singleton()->class_get_integer_constant(type,name);
        UtilityFunctions::push_error("Unknown native constant: ",type,".",name);
        return V();
    }
    if(subject.get_type()==Variant::DICTIONARY)return Dictionary(subject).get(name,V());
    bool valid=false;V result=subject.get_named(sn(name),valid);
    if(!valid)UtilityFunctions::push_error("Native member read failed: ",name," on ",subject.get_type());
    return result;
}
V set(V subject,const char *name,V value) {
    const StringName &key=sn(name);
    if(subject.get_type()==Variant::OBJECT) {
        Object *object=subject;
        if(auto access=native(object);access&&access->native_set(key,value))return subject;
        if(auto node=Object::cast_to<Node3D>(object)) {
            if(key==sn("global_position")){node->set_global_position(value);return subject;}
            if(key==sn("position")){node->set_position(value);return subject;}
            if(key==sn("rotation")){node->set_rotation(value);return subject;}
        }
        if(auto body=Object::cast_to<CharacterBody3D>(object);body&&key==sn("velocity")){body->set_velocity(value);return subject;}
        object->set(key,value);
    } else {bool valid=false;subject.set_named(key,value,valid);if(!valid)UtilityFunctions::push_error("Native member write failed: ",name);}
    return subject;
}
V index(V subject,V key) {bool valid=false;V result=subject.get(key,&valid);if(!valid)UtilityFunctions::push_error("Native index read failed: ",key);return result;}
V put(V subject,V key,V value) {bool valid=false;subject.set(key,value,&valid);if(!valid)UtilityFunctions::push_error("Native index write failed: ",key);return subject;}
// Argument addresses for a call. Almost every call site has few arguments, so the
// common case stays on the stack and only large calls touch the heap.
static constexpr int STACK_ARGS=8;
struct ArgPointers {
    const Variant *stack[STACK_ARGS];
    const Variant **pointers=stack;
    int count=0;
    std::vector<const Variant*> overflow;
    void operator+=(const Variant *argument) {
        if(count<STACK_ARGS)stack[count]=argument;
        else {
            if(overflow.empty()){overflow.reserve(STACK_ARGS+1);for(int i=0;i<STACK_ARGS;++i)overflow.push_back(stack[i]);}
            overflow.push_back(argument);
            pointers=overflow.data();
        }
        ++count;
    }
};
static V invoke_reference(V &subject,const char *name,std::initializer_list<V> arguments) {
    const StringName &key=sn(name);
    V result;
    if(subject.get_type()==Variant::OBJECT) {
        Object *object=subject;
        if(!object){UtilityFunctions::push_error("Native call on null: ",name);return V();}
        if(auto access=native(object)) {
            std::vector<V> args(arguments);
            if(access->native_call(key,args,result))return result;
        }
    }
    if(subject.get_type()==Variant::STRING && String(subject).begins_with("@class:")) {
        String type_string=String(subject).substr(7);
        CharString type_utf8=type_string.utf8();
        const char *type=type_utf8.get_data();
        if(name_is(name,"new")){
            if(name_is(type,"RandomNumberGenerator")){Ref<RandomNumberGenerator> value;value.instantiate();return V(value.ptr());}
            if(name_is(type,"AStar3D")){Ref<AStar3D> value;value.instantiate();return V(value.ptr());}
            if(name_is(type,"CapsuleShape3D")){Ref<CapsuleShape3D> value;value.instantiate();return V(value.ptr());}
            if(name_is(type,"PhysicsShapeQueryParameters3D")){Ref<PhysicsShapeQueryParameters3D> value;value.instantiate();return V(value.ptr());}
            return ClassDBSingleton::get_singleton()->instantiate(type_string);
        }
        Variant::Type builtin_type=Variant::NIL;
        #define LB_TYPE_IS(x) name_is(type,x)
        #include "generated/builtin_types.inc"
        #undef LB_TYPE_IS
        if(builtin_type!=Variant::NIL) {
            ArgPointers pointers;for(const auto &arg:arguments)pointers+=&arg;
            GDExtensionCallError error;Variant::callp_static(builtin_type,key,pointers.pointers,pointers.count,result,error);return result;
        }
        Array call_args;call_args.append(type_string);call_args.append(key);
        for(const auto &arg:arguments)call_args.append(arg);
        return ClassDBSingleton::get_singleton()->callv("class_call_static",call_args);
    }
    ArgPointers pointers;for(const auto &arg:arguments)pointers+=&arg;
    GDExtensionCallError error{};
    subject.callp(key,pointers.pointers,pointers.count,result,error);
    if(error.error!=GDEXTENSION_CALL_OK)UtilityFunctions::push_error("Native call failed: ",name," error=",error.error);
    return result;
}
V invoke(V subject,const char *name,std::initializer_list<V> arguments) {return invoke_reference(subject,name,arguments);}
V mutate(V subject,const char *name,std::initializer_list<V> arguments) {invoke_reference(subject,name,arguments);return subject;}
V binary(const char *name,V a,V b) {
    if(name_is(name,"is")) {
        String type=String(b).substr(7);
        CharString type_utf8=type.utf8();
        const char *t=type_utf8.get_data();
        if(name_is(t,"int"))return a.get_type()==Variant::INT;
        if(name_is(t,"Dictionary"))return a.get_type()==Variant::DICTIONARY;
        if(name_is(t,"Array"))return a.get_type()==Variant::ARRAY;
        if(name_is(t,"float"))return a.get_type()==Variant::FLOAT;
        return a.get_type()==Variant::OBJECT && ((Object*)a) && ClassDBSingleton::get_singleton()->is_parent_class(((Object*)a)->get_class(),type);
    }
    // Operator names arrive as literals from the generated dispatch, so the mapping is
    // resolved once per literal instead of building a std::string on every arithmetic op.
    static std::unordered_map<const char*,Variant::Operator> operations;
    auto found=operations.find(name);
    if(found==operations.end()) {
        static const std::pair<const char*,Variant::Operator> table[]={{"+",Variant::OP_ADD},{"-",Variant::OP_SUBTRACT},{"*",Variant::OP_MULTIPLY},{"/",Variant::OP_DIVIDE},{"%",Variant::OP_MODULE},{"==",Variant::OP_EQUAL},{"!=",Variant::OP_NOT_EQUAL},{"<",Variant::OP_LESS},{">",Variant::OP_GREATER},{"<=",Variant::OP_LESS_EQUAL},{">=",Variant::OP_GREATER_EQUAL},{"in",Variant::OP_IN},{"|",Variant::OP_BIT_OR},{"&",Variant::OP_BIT_AND},{"^",Variant::OP_BIT_XOR},{"<<",Variant::OP_SHIFT_LEFT},{">>",Variant::OP_SHIFT_RIGHT}};
        for(const auto &entry:table)if(name_is(name,entry.first)){found=operations.emplace(name,entry.second).first;break;}
    }
    if(found==operations.end()){UtilityFunctions::push_error("Invalid native operation: ",name," types=",a.get_type(),",",b.get_type());return V();}
    V result;bool valid;Variant::evaluate(found->second,a,b,result,valid);
    if(!valid)UtilityFunctions::push_error("Invalid native operation: ",name," types=",a.get_type(),",",b.get_type());
    return result;
}
V unary(const char *name,V a) {V result;bool valid;Variant::evaluate(name_is(name,"-")?Variant::OP_NEGATE:Variant::OP_BIT_NEGATE,a,V(),result,valid);return result;}
V builtin(const char *name,std::initializer_list<V> arguments) {
    std::vector<V> args(arguments);
    if(name_is(name,"load")||name_is(name,"preload"))return ResourceLoader::get_singleton()->load(args[0]);
    if(name_is(name,"bool"))return args.empty()?V(false):V(args[0].booleanize());
    if(name_is(name,"typeof"))return args.empty()?V(int64_t(0)):V(int64_t(args[0].get_type()));
    if(name_is(name,"Basis") && args.size()==9)return Basis(double(args[0]),double(args[1]),double(args[2]),double(args[3]),double(args[4]),double(args[5]),double(args[6]),double(args[7]),double(args[8]));
    if(name_is(name,"Transform3D") && args.size()==12)return Transform3D(Basis(double(args[0]),double(args[1]),double(args[2]),double(args[3]),double(args[4]),double(args[5]),double(args[6]),double(args[7]),double(args[8])),Vector3(double(args[9]),double(args[10]),double(args[11])));
    #include "generated/utilities.inc"
    Variant::Type builtin_type=Variant::NIL;
    #define LB_TYPE_IS(x) name_is(name,x)
    #include "generated/builtin_types.inc"
    #undef LB_TYPE_IS
    if(builtin_type!=Variant::NIL) {
        std::vector<GDExtensionConstVariantPtr> pointers;for(auto &arg:args)pointers.push_back(arg._native_ptr());
        Variant result;GDExtensionCallError error{};
        gdextension_interface::variant_construct(static_cast<GDExtensionVariantType>(builtin_type),result._native_ptr(),pointers.data(),pointers.size(),&error);
        if(error.error!=GDEXTENSION_CALL_OK)UtilityFunctions::push_error("Native constructor failed: ",name," error=",error.error);
        return result;
    }
    if(name_is(name,"float"))return args.empty()?V(0.0):V(double(args[0]));
    if(name_is(name,"int"))return args.empty()?V(int64_t(0)):V(int64_t(args[0]));
    if(name_is(name,"str"))return args[0].stringify();
    if(name_is(name,"is_instance_valid"))return args[0].get_type()==Variant::OBJECT && ((Object*)args[0]) && UtilityFunctions::is_instance_id_valid(((Object*)args[0])->get_instance_id());
    if(name_is(name,"range")) {
        int64_t start=args.size()>1?int64_t(args[0]):0;
        int64_t end=args.size()>1?int64_t(args[1]):int64_t(args[0]);
        int64_t step=args.size()>2?int64_t(args[2]):1;
        Array result;for(int64_t i=start;step>0?i<end:i>end;i+=step)result.append(i);return result;
    }
    UtilityFunctions::push_error("Unknown native builtin: ",name);return V();
}
}
