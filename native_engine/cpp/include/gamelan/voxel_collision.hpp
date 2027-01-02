#pragma once
#include "gamelan/voxel_world.hpp"
#include <algorithm>
#include <cmath>
#include <limits>

namespace gamelan {

// Block coordinates are cell centres in X/Z and the bottom face in Y.
inline bool voxel_is_climbable(const VoxelBlock& block) noexcept { return block.shape == 4; }
inline bool voxel_emits_light(const VoxelBlock& block) noexcept { return block.shape == 5; }

inline void voxel_local_xz(const VoxelBlock& block, float world_x, float world_z,
                           float& x, float& z) noexcept {
    const float dx = world_x - static_cast<float>(block.x);
    const float dz = world_z - static_cast<float>(block.z);
    switch ((block.rotation % 4 + 4) % 4) {
        case 1: x = -dz; z = dx; break;
        case 2: x = -dx; z = -dz; break;
        case 3: x = dz;  z = -dx; break;
        default: x = dx; z = dz; break;
    }
}

// Returns the top of the walkable surface at a world X/Z position, or
// negative infinity where the shape has no supporting surface.
inline float voxel_surface_height(const VoxelBlock& block, float world_x,
                                  float world_z, float terrain_base) noexcept {
    if (voxel_is_climbable(block)) return -std::numeric_limits<float>::infinity();
    float x = 0.0F, z = 0.0F;
    voxel_local_xz(block, world_x, world_z, x, z);
    if (std::abs(x) > 0.5F || std::abs(z) > 0.5F)
        return -std::numeric_limits<float>::infinity();
    float height = 0.0F;
    switch (block.shape) {
        case 1: height = z <= 0.0F ? 1.0F : 0.5F; break; // stair
        case 2: height = 0.5F - z; break;                 // rising wedge
        case 3: height = (x <= 0.0F && z <= 0.0F) ? 1.0F : 0.5F; break;
        case 5:
            if (std::abs(x) > 0.18F || std::abs(z) > 0.18F)
                return -std::numeric_limits<float>::infinity();
            height = 0.92F;
            break;
        default: height = 1.0F; break;
    }
    return terrain_base + static_cast<float>(block.y - 1) + height;
}

inline float voxel_player_surface_height(const VoxelBlock& block, float world_x,
                                            float world_z, float terrain_base,
                                            float radius = 0.32F) noexcept {
    float surface = voxel_surface_height(block, world_x, world_z, terrain_base);
    for (float dx : {-radius, radius}) {
        for (float dz : {-radius, radius}) {
            surface = std::max(surface,
                voxel_surface_height(block, world_x + dx, world_z + dz, terrain_base));
        }
    }
    return surface;
}

inline float voxel_step_height(const VoxelBlock& block, float world_x,
                                  float world_z, float terrain_base) noexcept {
    // Slopes use the centre sample to avoid floating the player above the ramp.
    // Discrete steps use the footprint so the player can climb their leading edge.
    if (block.shape == 2)
        return voxel_surface_height(block, world_x, world_z, terrain_base);
    return voxel_player_surface_height(block, world_x, world_z, terrain_base);
}

inline bool voxel_overlaps_player(const VoxelBlock& block, float world_x,
                                  float feet_y, float world_z,
                                  float player_height, float terrain_base) noexcept {
    const float top = voxel_player_surface_height(block, world_x, world_z, terrain_base);
    if (!std::isfinite(top)) return false;
    const float bottom = terrain_base + static_cast<float>(block.y - 1);
    return feet_y + player_height > bottom + 0.015F && feet_y < top - 0.015F;
}

} // namespace gamelan
