// Native replacement for the vertex loop in src/characters/cosmetics.gd::Mesher.build.
// Produces the same triangles, flat per-face normals and per-triangle vertex colours as
// the GDScript, through packed arrays instead of SurfaceTool (not in the build profile).
#include "mesh_kit.hpp"
#include <godot_cpp/classes/array_mesh.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/core/math.hpp>

namespace lastbell {
using namespace godot;

void LastBellMeshKit::reset() { pieces.clear(); }

void LastBellMeshKit::box(Vector3 size, Vector3 center, Color color, bool emissive, Vector3 rotation_deg) {
    pieces.push_back({size, center, color, rotation_deg, emissive});
}

MeshInstance3D *LastBellMeshKit::commit(Node3D *parent, bool emissive, const PackedVector3Array &unit_faces) {
    PackedVector3Array vertices, normals;
    PackedColorArray colors;
    for (const Piece &piece : pieces) {
        if (piece.emissive != emissive) continue;
        const Basis basis = Basis::from_euler(piece.rotation * (Math::PI / 180.0));
        for (int64_t i = 0; i + 2 < unit_faces.size(); i += 3) {
            Vector3 corner[3];
            for (int k = 0; k < 3; ++k) {
                const Vector3 &face = unit_faces[i + k];
                corner[k] = basis.xform(Vector3(face.x * piece.size.x, face.y * piece.size.y, face.z * piece.size.z));
            }
            const Vector3 normal = -((corner[1] - corner[0]).cross(corner[2] - corner[0]).normalized());
            for (int k = 0; k < 3; ++k) {
                vertices.push_back(corner[k] + piece.center);
                normals.push_back(normal);
                colors.push_back(piece.color);
            }
        }
    }
    if (vertices.is_empty()) return nullptr;
    Array arrays;
    arrays.resize(Mesh::ARRAY_MAX);
    arrays[Mesh::ARRAY_VERTEX] = vertices;
    arrays[Mesh::ARRAY_NORMAL] = normals;
    arrays[Mesh::ARRAY_COLOR] = colors;
    Ref<ArrayMesh> mesh; mesh.instantiate();
    mesh->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES, arrays);
    auto node = memnew(MeshInstance3D);
    node->set_mesh(mesh);
    if (parent != nullptr) parent->add_child(node);
    return node;
}

void LastBellMeshKit::_bind_methods() {
    ClassDB::bind_method(D_METHOD("box", "size", "center", "color", "emissive", "rotation_deg"), &LastBellMeshKit::box, DEFVAL(false), DEFVAL(Vector3()));
    ClassDB::bind_method(D_METHOD("reset"), &LastBellMeshKit::reset);
    ClassDB::bind_method(D_METHOD("box_count"), &LastBellMeshKit::box_count);
    ClassDB::bind_method(D_METHOD("commit", "parent", "emissive", "unit_faces"), &LastBellMeshKit::commit);
}
}
