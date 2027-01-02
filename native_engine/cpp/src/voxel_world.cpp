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
    const VoxelBlock* result = nullptr;
    for (int y = std::numeric_limits<int>::min(); y < std::numeric_limits<int>::max(); ++y) {
        const auto* block = find(x, y, z);
        if (block) result = block;
        if (result && y >= result->y) break;
    }
    if (result) return result;
    // Sparse columns need not start at y=1. Scan entries as a fallback.
    for (const auto& [coord, block] : blocks_) {
        if (coord.x == x && coord.z == z && (!result || block.y > result->y)) result = &block;
    }
    return result;
}

void VoxelWorld::clear() noexcept { blocks_.clear(); }
void VoxelWorld::reserve(std::size_t count) { blocks_.reserve(count); }
std::size_t VoxelWorld::size() const noexcept { return blocks_.size(); }
bool VoxelWorld::empty() const noexcept { return blocks_.empty(); }
const VoxelWorld::Storage& VoxelWorld::entries() const noexcept { return blocks_; }

bool VoxelWorld::assign(const Storage& entries) {
    Storage replacement;
    replacement.reserve(entries.size());
    for (const auto& [coord, block] : entries) {
        if (coord.x != block.x || coord.y != block.y || coord.z != block.z) return false;
        if (!replacement.emplace(coord, block).second) return false;
    }
    blocks_.swap(replacement);
    return true;
}

} // namespace gamelan
