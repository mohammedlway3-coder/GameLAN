#include "gamelan/voxel_world.hpp"
#include <cstdint>
namespace gamelan {
namespace {
std::uint64_t mix(std::uint64_t v) noexcept {
 v^=v>>30U;v*=UINT64_C(0xbf58476d1ce4e5b9);v^=v>>27U;v*=UINT64_C(0x94d049bb133111eb);return v^(v>>31U);
}
}
std::size_t VoxelCoordHash::operator()(const VoxelCoord& c) const noexcept {
 const auto x=mix(static_cast<std::uint32_t>(c.x));
 const auto y=mix(static_cast<std::uint32_t>(c.y)+UINT64_C(0x9e3779b9));
 const auto z=mix(static_cast<std::uint32_t>(c.z)+UINT64_C(0x85ebca6b));
 return static_cast<std::size_t>(x^(y<<1U)^(z<<2U));
}
std::size_t VoxelWorld::ColumnHash::operator()(const ColumnCoord& c) const noexcept {
 const auto x=mix(static_cast<std::uint32_t>(c.x));
 const auto z=mix(static_cast<std::uint32_t>(c.z)+UINT64_C(0x9e3779b9));
 return static_cast<std::size_t>(x^(z<<1U));
}
bool VoxelWorld::insert(VoxelBlock b) {
 const VoxelCoord p{b.x,b.y,b.z};const auto [it,added]=blocks_.emplace(p,b);
 if (added) {
  columns_[ColumnCoord{b.x,b.z}].insert(b.y);
  ++revision_;
 }
 return added;
}
bool VoxelWorld::erase(int x,int y,int z) noexcept {
 if(blocks_.erase(VoxelCoord{x,y,z})==0)return false;
 const ColumnCoord p{x,z};const auto it=columns_.find(p);
 if(it!=columns_.end()){it->second.erase(y);if(it->second.empty())columns_.erase(it);}++revision_;return true;
}
const VoxelBlock* VoxelWorld::find(int x,int y,int z) const noexcept {
 const auto it=blocks_.find(VoxelCoord{x,y,z});return it==blocks_.end()?nullptr:&it->second;
}
VoxelBlock* VoxelWorld::find(int x,int y,int z) noexcept {
 const auto it=blocks_.find(VoxelCoord{x,y,z});return it==blocks_.end()?nullptr:&it->second;
}
const VoxelBlock* VoxelWorld::highest_at(int x,int z) const noexcept {
 const auto it=columns_.find(ColumnCoord{x,z});if(it==columns_.end()||it->second.empty())return nullptr;
 return find(x,*it->second.rbegin(),z);
}
void VoxelWorld::clear() noexcept {if(!blocks_.empty()){blocks_.clear();columns_.clear();++revision_;}}
void VoxelWorld::reserve(std::size_t n){blocks_.reserve(n);}
std::size_t VoxelWorld::size() const noexcept{return blocks_.size();}
bool VoxelWorld::empty() const noexcept{return blocks_.empty();}
const VoxelWorld::Storage& VoxelWorld::entries() const noexcept{return blocks_;}
std::uint64_t VoxelWorld::revision() const noexcept{return revision_;}
bool VoxelWorld::assign(const Storage& input){
 Storage next;std::unordered_map<ColumnCoord,std::set<int>,ColumnHash> cols;next.reserve(input.size());
 for(const auto& [p,b]:input){if(p.x!=b.x||p.y!=b.y||p.z!=b.z)return false;if(!next.emplace(p,b).second)return false;cols[ColumnCoord{b.x,b.z}].insert(b.y);}
 blocks_.swap(next);columns_.swap(cols);++revision_;return true;
}
} // namespace gamelan
