#pragma once
#include <cstddef>
#include <cstdint>
#include <set>
#include <unordered_map>
namespace gamelan {
struct VoxelCoord final { int x=0; int y=0; int z=0; friend bool operator==(const VoxelCoord&,const VoxelCoord&)=default; };
struct VoxelCoordHash final { std::size_t operator()(const VoxelCoord&) const noexcept; };
struct VoxelBlock final { int x=0; int y=0; int z=0; int material=0; int shape=0; int rotation=0; };
class VoxelWorld final {
public:
 using Storage=std::unordered_map<VoxelCoord,VoxelBlock,VoxelCoordHash>;
 bool insert(VoxelBlock);
 bool erase(int x,int y,int z) noexcept;
 const VoxelBlock* find(int x,int y,int z) const noexcept;
 VoxelBlock* find(int x,int y,int z) noexcept;
 const VoxelBlock* highest_at(int x,int z) const noexcept;
 void clear() noexcept;
 void reserve(std::size_t);
 std::size_t size() const noexcept;
 bool empty() const noexcept;
 const Storage& entries() const noexcept;
 std::uint64_t revision() const noexcept;
 bool assign(const Storage&);
private:
 struct ColumnCoord final { int x; int z; friend bool operator==(const ColumnCoord&,const ColumnCoord&)=default; };
 struct ColumnHash final { std::size_t operator()(const ColumnCoord&) const noexcept; };
 Storage blocks_;
 std::uint64_t revision_{0};
 std::unordered_map<ColumnCoord,std::set<int>,ColumnHash> columns_;
};
} // namespace gamelan
