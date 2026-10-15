#include "voxel_kernel.hpp"
#include <godot_cpp/classes/array_mesh.hpp>
#include <godot_cpp/classes/mesh_instance3d.hpp>
#include <godot_cpp/classes/box_shape3d.hpp>

namespace lastbell {
static constexpr int X=160,Y=26,Z=160,OX=-80,OY=-1,OZ=-80;
static constexpr int dirs[6][3]={{1,0,0},{-1,0,0},{0,1,0},{0,-1,0},{0,0,1},{0,0,-1}};
LastBellVoxelKernel::LastBellVoxelKernel(){register_native(this,this);cells.resize(X*Y*Z);cells.fill(0);}
void LastBellVoxelKernel::set_block(int64_t x,int64_t y,int64_t z,int64_t block){x-=OX;y-=OY;z-=OZ;if(x>=0&&y>=0&&z>=0&&x<X&&y<Y&&z<Z)cells.set((y*Z+z)*X+x,block);}
int64_t LastBellVoxelKernel::get_block(int64_t x,int64_t y,int64_t z) const{x-=OX;y-=OY;z-=OZ;return x<0||y<0||z<0||x>=X||y>=Y||z>=Z?0:cells[(y*Z+z)*X+x];}
void LastBellVoxelKernel::fill(Vector3i a,Vector3i b,int64_t block){auto p=cells.ptrw();for(int y=std::max(0,std::min(a.y,b.y)-OY);y<=std::min(Y-1,std::max(a.y,b.y)-OY);++y)for(int z=std::max(0,std::min(a.z,b.z)-OZ);z<=std::min(Z-1,std::max(a.z,b.z)-OZ);++z)for(int x=std::max(0,std::min(a.x,b.x)-OX);x<=std::min(X-1,std::max(a.x,b.x)-OX);++x)p[(y*Z+z)*X+x]=block;}
int64_t LastBellVoxelKernel::top_surface(int64_t x,int64_t z) const{for(int y=OY+Y-1;y>=OY;--y)if(get_block(x,y,z)!=0)return y+1;return OY;}

// Flush ground pass: soft ground (grass) bordering a hard surface becomes that surface's
// edge block (curbs, shoulders), and soft ground at the foot of a wall becomes a foundation
// strip. Only the y=-1 layer changes, so collision and navigation are unaffected.
int64_t LastBellVoxelKernel::organize_ground(int64_t soft,Dictionary edges,int64_t foundation){
    std::vector<uint8_t> out(size_t(X)*Z,0);
    auto raw=cells.ptr();
    auto at=[&](int x,int y,int z)->int{return x<0||z<0||x>=X||z>=Z||y<0||y>=Y?-1:raw[(y*Z+z)*X+x];};
    const int nx[4]={1,-1,0,0},nz[4]={0,0,1,-1};
    int64_t changed=0;
    for(int z=0;z<Z;++z)for(int x=0;x<X;++x){
        if(at(x,0,z)!=soft||at(x,1,z)!=0)continue;
        int edge=-1;
        for(int d=0;d<4&&edge<0;++d){
            int g=at(x+nx[d],0,z+nz[d]);
            if(g>0&&at(x+nx[d],1,z+nz[d])==0&&edges.has(g))edge=int(edges[g]);
        }
        if(edge<0&&foundation>=0)for(int d=0;d<4&&edge<0;++d){
            int a=at(x+nx[d],1,z+nz[d]),b=at(x+nx[d],2,z+nz[d]),c=at(x+nx[d],3,z+nz[d]);
            if(a>0&&b>0&&c>0&&a!=7&&a!=8&&b!=8)edge=int(foundation);
        }
        if(edge>=0){out[size_t(z)*X+x]=uint8_t(edge);++changed;}
    }
    auto w=cells.ptrw();
    for(int z=0;z<Z;++z)for(int x=0;x<X;++x)if(out[size_t(z)*X+x])w[(0*Z+z)*X+x]=out[size_t(z)*X+x];
    return changed;
}
struct Surface {
    std::vector<Vector3> positions,normals;
    std::vector<Vector2> uv;
    std::vector<Color> colors;
    std::vector<float> tangents;
    std::vector<int32_t> indices;
    void append_face(const Surface &source,int base) {
        int target=positions.size();
        positions.insert(positions.end(),source.positions.begin()+base,source.positions.begin()+base+4);
        normals.insert(normals.end(),source.normals.begin()+base,source.normals.begin()+base+4);
        uv.insert(uv.end(),source.uv.begin()+base,source.uv.begin()+base+4);
        colors.insert(colors.end(),source.colors.begin()+base,source.colors.begin()+base+4);
        tangents.insert(tangents.end(),source.tangents.begin()+base*4,source.tangents.begin()+(base+4)*4);
        for(int i=source.indices.size()-6;i<int(source.indices.size());++i)indices.push_back(source.indices[i]-base+target);
    }
    Array pack() const {
        PackedVector3Array p,n;PackedVector2Array t;PackedColorArray c;PackedFloat32Array tan;PackedInt32Array ind;
        p.resize(positions.size());n.resize(normals.size());t.resize(uv.size());c.resize(colors.size());tan.resize(tangents.size());ind.resize(indices.size());
        std::copy(positions.begin(),positions.end(),p.ptrw());std::copy(normals.begin(),normals.end(),n.ptrw());std::copy(uv.begin(),uv.end(),t.ptrw());std::copy(colors.begin(),colors.end(),c.ptrw());std::copy(tangents.begin(),tangents.end(),tan.ptrw());std::copy(indices.begin(),indices.end(),ind.ptrw());
        Array a;a.resize(Mesh::ARRAY_MAX);a[Mesh::ARRAY_VERTEX]=p;a[Mesh::ARRAY_NORMAL]=n;a[Mesh::ARRAY_TEX_UV]=t;a[Mesh::ARRAY_COLOR]=c;a[Mesh::ARRAY_TANGENT]=tan;a[Mesh::ARRAY_INDEX]=ind;return a;
    }
};
Node3D *LastBellVoxelKernel::build_native_mesh(Ref<Material> opaque,Ref<Material> glass,PackedInt32Array tiles,PackedByteArray solid,PackedByteArray occludes,Array corners,Array uvs,Array aos,Dictionary tree_logs){
    std::vector<Surface> surfaces(26);
    Surface shadow_opaque;
    auto raw=cells.ptr();
    auto local=[&](int x,int y,int z)->int{return x<0||y<0||z<0||x>=X||y>=Y||z>=Z?0:raw[(y*Z+z)*X+x];};
    Vector3 corner[6][4];Vector2 uv[6][4];Vector3i samples[6][4][3];Vector3 tangent[6];double handed[6];
    for(int f=0;f<6;++f){for(int k=0;k<4;++k){corner[f][k]=Array(corners[f])[k];uv[f][k]=Array(uvs[f])[k];for(int j=0;j<3;++j)samples[f][k][j]=Array(Array(aos[f])[k])[j];}auto a=corner[f][1]-corner[f][0];auto b=corner[f][2]-corner[f][0];auto ua=uv[f][1]-uv[f][0];auto ub=uv[f][2]-uv[f][0];double inverse=1.0/(ua.x*ub.y-ub.x*ua.y);tangent[f]=((a*ub.y-b*ua.y)*inverse).normalized();auto bitangent=((b*ua.x-a*ub.x)*inverse).normalized();handed[f]=Vector3(dirs[f][0],dirs[f][1],dirs[f][2]).cross(tangent[f]).dot(bitangent)<0?-1:1;}
    constexpr double curve[4]={0.5,0.67,0.84,1.0},shade[6]={0.9,0.9,1.0,0.7,0.95,0.95};
    for(int y=0;y<Y;++y)for(int z=0;z<Z;++z)for(int x=0;x<X;++x){int block=raw[(y*Z+z)*X+x];if(!block||block==8||(block==7&&tree_logs.has(Vector3i(x+OX,y+OY,z+OZ))))continue;int group=block==12?25:(z/32)*5+x/32;auto &s=surfaces[group];
        for(int f=0;f<6;++f){if(f==3&&y==0)continue;int adjacent=local(x+dirs[f][0],y+dirs[f][1],z+dirs[f][2]);if(adjacent&&(solid[adjacent]||(adjacent==block&&(block==12||block==35||block==36))))continue;int base=s.positions.size();int tile=tiles[block*6+f];double tx=(tile%8)*80+8,ty=(tile/8)*80+8;int ao[4];
            for(int k=0;k<4;++k){auto a=samples[f][k][0],b=samples[f][k][1],c=samples[f][k][2];int s1=occludes[local(x+a.x,y+a.y,z+a.z)],s2=occludes[local(x+b.x,y+b.y,z+b.z)],cn=occludes[local(x+c.x,y+c.y,z+c.z)];int level=s1&&s2?0:3-s1-s2-cn;ao[k]=level;double light=curve[level]*shade[f];s.positions.push_back(Vector3(x+OX,y+OY,z+OZ)+corner[f][k]);s.normals.emplace_back(dirs[f][0],dirs[f][1],dirs[f][2]);s.uv.emplace_back((tx+uv[f][k].x*64)/640,(ty+uv[f][k].y*64)/480);s.colors.emplace_back(light,light,light,1);s.tangents.insert(s.tangents.end(),{tangent[f].x,tangent[f].y,tangent[f].z,float(handed[f])});}
            if(ao[0]+ao[2]>ao[1]+ao[3])s.indices.insert(s.indices.end(),{base,base+1,base+3,base+1,base+2,base+3});else s.indices.insert(s.indices.end(),{base,base+1,base+2,base,base+2,base+3});
            if(group!=25)shadow_opaque.append_face(s,base);
        }
    }
    auto root=memnew(Node3D);root->set_name("VoxelMesh");add_child(root);
    for(int i=0;i<26;++i){if(surfaces[i].positions.empty())continue;Ref<ArrayMesh> mesh;mesh.instantiate();mesh->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES,surfaces[i].pack());mesh->surface_set_material(0,i==25?glass:opaque);auto instance=memnew(MeshInstance3D);instance->set_name(i==25?String("Glass"):String("Chunk_")+String::num_int64(i));instance->set_mesh(mesh);instance->set_cast_shadows_setting(GeometryInstance3D::SHADOW_CASTING_SETTING_OFF);root->add_child(instance);}
    Ref<ArrayMesh> shadow_mesh;shadow_mesh.instantiate();
    if(!shadow_opaque.positions.empty()){shadow_mesh->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES,shadow_opaque.pack());shadow_mesh->surface_set_material(0,opaque);}
    if(!surfaces[25].positions.empty()){shadow_mesh->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES,surfaces[25].pack());shadow_mesh->surface_set_material(shadow_mesh->get_surface_count()-1,glass);}
    auto caster=memnew(MeshInstance3D);caster->set_name("TerrainShadow");caster->set_mesh(shadow_mesh);caster->set_cast_shadows_setting(GeometryInstance3D::SHADOW_CASTING_SETTING_SHADOWS_ONLY);root->add_child(caster);
    return root;
}
struct Rect {int x0,x1,z0,z1,y0;uint64_t key()const{return uint64_t(x0)|(uint64_t(x1)<<8)|(uint64_t(z0)<<16)|(uint64_t(z1)<<24);}};
StaticBody3D *LastBellVoxelKernel::build_native_collision(){
    auto body=memnew(StaticBody3D);body->set_name("VoxelCollision");std::vector<Rect> active;auto raw=cells.ptr();
    auto emit=[&](const Rect &r,int y1){Vector3 size(r.x1-r.x0+1,y1-r.y0+1,r.z1-r.z0+1);Ref<BoxShape3D> shape;shape.instantiate();shape->set_size(size);int owner=body->create_shape_owner(body);body->shape_owner_add_shape(owner,shape);Vector3 center=Vector3(OX+r.x0,OY+r.y0,OZ+r.z0)+size*0.5;body->shape_owner_set_transform(owner,Transform3D(Basis(),center));};
    for(int y=0;y<Y;++y){std::vector<uint8_t> used(X*Z,0);std::vector<Rect> next;std::unordered_map<uint64_t,int> lookup;for(int i=0;i<int(active.size());++i)lookup[active[i].key()]=i;std::vector<bool> continued(active.size(),false);
        for(int z=0;z<Z;++z)for(int x=0;x<X;++x){if(used[z*X+x]||!raw[(y*Z+z)*X+x])continue;int x1=x;while(x1+1<X&&!used[z*X+x1+1]&&raw[(y*Z+z)*X+x1+1])++x1;int z1=z;while(z1+1<Z){bool ok=true;for(int xx=x;xx<=x1;++xx)if(used[(z1+1)*X+xx]||!raw[(y*Z+z1+1)*X+xx]){ok=false;break;}if(!ok)break;++z1;}for(int zz=z;zz<=z1;++zz)for(int xx=x;xx<=x1;++xx)used[zz*X+xx]=1;Rect rect{x,x1,z,z1,y};auto found=lookup.find(rect.key());if(found!=lookup.end()){rect.y0=active[found->second].y0;continued[found->second]=true;}next.push_back(rect);}
        for(int i=0;i<int(active.size());++i)if(!continued[i])emit(active[i],y-1);active=std::move(next);
    }
    for(auto &rect:active)emit(rect,Y-1);add_child(body);return body;
}
bool LastBellVoxelKernel::native_get(const StringName &name,Variant &out)const{if(name==sn("cells")){out=cells;return true;}return false;}
bool LastBellVoxelKernel::native_set(const StringName &name,const Variant &value){if(name==sn("cells")){cells=value;return true;}return false;}
bool LastBellVoxelKernel::native_call(const StringName &name,const std::vector<Variant> &args,Variant &out){if(name==sn("get_block")){out=get_block(args[0],args[1],args[2]);return true;}if(name==sn("top_surface")){out=top_surface(args[0],args[1]);return true;}return false;}
void LastBellVoxelKernel::_bind_methods(){ClassDB::bind_method(D_METHOD("get_cells"),&LastBellVoxelKernel::get_cells);ClassDB::bind_method(D_METHOD("set_cells","value"),&LastBellVoxelKernel::set_cells);ADD_PROPERTY(PropertyInfo(Variant::PACKED_BYTE_ARRAY,"cells"),"set_cells","get_cells");ClassDB::bind_method(D_METHOD("set_block","x","y","z","block"),&LastBellVoxelKernel::set_block);ClassDB::bind_method(D_METHOD("get_block","x","y","z"),&LastBellVoxelKernel::get_block);ClassDB::bind_method(D_METHOD("fill","a","b","block"),&LastBellVoxelKernel::fill);ClassDB::bind_method(D_METHOD("top_surface","x","z"),&LastBellVoxelKernel::top_surface);ClassDB::bind_method(D_METHOD("organize_ground","soft","edges","foundation"),&LastBellVoxelKernel::organize_ground);ClassDB::bind_method(D_METHOD("build_native_mesh","opaque","glass","tiles","solid","occludes","corners","uvs","aos","tree_logs"),&LastBellVoxelKernel::build_native_mesh);ClassDB::bind_method(D_METHOD("build_native_collision"),&LastBellVoxelKernel::build_native_collision);}
}
