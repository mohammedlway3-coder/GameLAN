#include "gamelan/voxel_world.hpp"

#include <algorithm>
#include <cmath>
#include <limits>

namespace gamelan {
namespace {
std::uint64_t mix(std::uint64_t value) noexcept {
    value ^= value >> 30U;
    value *= UINT64_C(0xbf58476d1ce4e5b9);
    value ^= value >> 27U;
    value *= UINT64_C(0x94d049bb133111eb);
    return value ^ (value >> 31U);
}
}

std::size_t VoxelCoordHash::operator()(const VoxelCoord& value) const noexcept {
    const auto x = mix(static_cast<std::uint32_t>(value.x));
    const auto y = mix(static_cast<std::uint32_t>(value.y) + UINT64_C(0x9e3779b9));
    const auto z = mix(static_cast<std::uint32_t>(value.z) + UINT64_C(0x85ebca6b));
    return static_cast<std::size_t>(x ^ (y << 1U) ^ (z << 2U));
}

bool VoxelWorld::insert(VoxelBlock block) {
    const VoxelCoord coord{block.x, block.y, block.z};
    return blocks_.emplace(coord, block).second;
}

bool VoxelWorld::erase(int x, int y, int z) noexcept {
    return blocks_.erase(VoxelCoord{x, y, z}) != 0;
}

const VoxelBlock* VoxelWorld::find(int x, int y, int z) const noexcept {
    const auto it = blocks_.find(VoxelCoord{x, y, z});
    return it == blocks_.end() ? nullptr : &it->second;
}

VoxelBlock* VoxelWorld::find(int x, int y, int z) noexcept {
    const auto it = blocks_.find(VoxelCoord{x, y, z});
    return it == blocks_.end() ? nullptr : &it->second;
}

const VoxelBlock* VoxelWorld::highest_at(int x, int z) const noexcept {
    const auto column = columns_.find(ColumnCoord{x, z});
    if (column == columns_.end() || column->second.empty()) return nullptr;
    return find(x, *column->second.rbegin(), z);
}

std::size_t VoxelWorld::ColumnHash::operator()(const ColumnCoord& c) const noexcept {
    const auto x = mix(static_cast<std::uint32_t>(c.x));
    const auto z = mix(static_cast<std::uint32_t>(c.z) + UINT64_C(0x9e3779b9));
    return static_cast<std::size_t>(x ^ (z << 1U));
}

