#include "gamelan/voxel_raycast.hpp"
#include <algorithm>
#include <cmath>
#include <limits>
namespace gamelan {
namespace {
constexpr float epsilon=1.0e-6F;
int cell_for(float v) noexcept { return static_cast<int>(std::floor(v+0.5F)); }
float first_boundary_time(float origin,float direction,int cell,int step) noexcept {
 if(step==0||std::abs(direction)<epsilon)return std::numeric_limits<float>::infinity();
 const float boundary=float(cell)+(step>0?0.5F:-0.5F);
 return std::max(0.0F,(boundary-origin)/direction);
}
}
VoxelRayHit raycast_voxels(const VoxelWorld& world,const Ray3& ray,float max_distance,
                           TerrainHeightFunction terrain_height) noexcept {
 VoxelRayHit out{};
 if(!terrain_height||!std::isfinite(max_distance)||max_distance<0.0F||
    !std::isfinite(ray.origin_x)||!std::isfinite(ray.origin_y)||!std::isfinite(ray.origin_z))return out;
 const float len2=ray.direction_x*ray.direction_x+ray.direction_y*ray.direction_y+ray.direction_z*ray.direction_z;
 if(!std::isfinite(len2)||len2<epsilon)return out;
 const float inv=1.0F/std::sqrt(len2),dx=ray.direction_x*inv,dy=ray.direction_y*inv,dz=ray.direction_z*inv;
 const int sx=(dx>epsilon)-(dx< -epsilon),sy=(dy>epsilon)-(dy< -epsilon),sz=(dz>epsilon)-(dz< -epsilon);
 int x=cell_for(ray.origin_x),z=cell_for(ray.origin_z);
 float ground=terrain_height(float(x),float(z));if(!std::isfinite(ground))return out;
 int y=int(std::floor(ray.origin_y-ground))+1;
 float tx=first_boundary_time(ray.origin_x,dx,x,sx),tz=first_boundary_time(ray.origin_z,dz,z,sz);
 const float dtx=sx==0?std::numeric_limits<float>::infinity():1.0F/std::abs(dx);
 const float dtz=sz==0?std::numeric_limits<float>::infinity():1.0F/std::abs(dz);
 float current=0.0F;VoxelCoord previous{};bool has_previous=false;
 for(int i=0;i<4096&&current<=max_distance;++i){
  ground=terrain_height(float(x),float(z));if(!std::isfinite(ground))return out;
  if(ray.origin_y+dy*current<=ground+epsilon){
   out={true,true,{x,1,z},previous,has_previous,current};return out;
  }
  if(y>=1&&y<=15&&world.find(x,y,z)){
   out={true,false,{x,y,z},previous,has_previous,current};return out;
  }
  const float ty=std::abs(dy)<epsilon?std::numeric_limits<float>::infinity():
   std::max(current,((dy>0.0F?ground+float(y):ground+float(y-1))-ray.origin_y)/dy);
  const float next=std::min({tx,ty,tz});
  if(!std::isfinite(next)||next>max_distance)break;
  previous={x,y,z};has_previous=true;current=next;
  if(tx<=next+epsilon){x+=sx;tx+=dtx;}
  else if(tz<=next+epsilon){z+=sz;tz+=dtz;}
  else {y+=sy;}
 }
 return out;
}
} // namespace gamelan
