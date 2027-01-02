#pragma once

#include "gamelan/voxel_world.hpp"

namespace gamelan {
struct Ray3 final {
    float origin_x{0.0F}, origin_y{0.0F}, origin_z{0.0F};
    float direction_x{0.0F}, direction_y{0.0F}, direction_z{-1.0F};
};
struct VoxelRayHit final {
    bool hit{false};
    bool ground{false};
    VoxelCoord voxel{};
    VoxelCoord previous{};
    bool has_previous{false};
    float distance{0.0F};
};
using TerrainHeightFunction = float (*)(float, float);
VoxelRayHit raycast_voxels(const VoxelWorld&, const Ray3&, float,
                           TerrainHeightFunction) noexcept;
} // namespace gamelan
