#include "gamelan/engine_runtime.hpp"
#include "gamelan/material.hpp"
#include "gamelan/voxel_world.hpp"
#include "gamelan/voxel_collision.hpp"
#include "gamelan/voxel_raycast.hpp"
#include "gamelan/physics_world.hpp"

#include <cassert>
#include <cmath>
#include <stdexcept>

namespace { float flat_terrain(float,float){return 0.0F;} }

int main() {
    gamelan::EngineRuntime runtime;
    const auto step = runtime.advance(1.0 / 30.0);
    assert(step.fixed_updates == 2);
    assert(step.interpolation >= 0.0 && step.interpolation < 1.0);
    const auto stalled = runtime.advance(10.0);
    assert(stalled.frame_seconds <= 0.25);
    assert(stalled.fixed_updates <= 5);
    const auto invalid = runtime.advance(-1.0);
    assert(invalid.frame_seconds == 0.0);
    runtime.reset();
    const auto after_reset = runtime.advance(0.0);
    assert(after_reset.fixed_updates == 0);
    assert(std::abs(after_reset.interpolation) < 1e-9);
    bool rejected = false;
    try { gamelan::EngineRuntime bad(0.0); } catch (const std::invalid_argument&) { rejected = true; }
    assert(rejected);

    assert(gamelan::BlockMaterialLibrary::count() == 5);
    for (int i = 0; i < 5; ++i) {
        const auto& material = gamelan::BlockMaterialLibrary::get(i);
        assert(gamelan::BlockMaterialLibrary::valid(material));
        assert(material.roughness >= 0.04F && material.roughness <= 1.0F);
    }
    assert(gamelan::BlockMaterialLibrary::get(-20).name == gamelan::BlockMaterialLibrary::get(0).name);
    assert(gamelan::BlockMaterialLibrary::get(100).name == gamelan::BlockMaterialLibrary::get(4).name);
    const gamelan::MaterialProperties invalid_material{"bad", {1.2F, 0, 0}, 0.5F, 0, 1};
    assert(!gamelan::BlockMaterialLibrary::valid(invalid_material));

    gamelan::VoxelWorld world;
    assert(world.empty());
    assert(world.insert({2, 1, -3, 0, 2, 3}));
    assert(world.insert({2, 4, -3, 2}));
    assert(world.insert({-5, 2, 8, 1}));
    assert(!world.insert({2, 4, -3, 3}));
    assert(world.size() == 3);
    const auto inserted_revision=world.revision();
    assert(inserted_revision>=3);
    assert(world.find(2, 1, -3) != nullptr);
    assert(world.find(2, 1, -3)->shape == 2 && world.find(2, 1, -3)->rotation == 3);
    assert(world.find(2, 4, -3)->material == 2);
    assert(world.highest_at(2, -3)->y == 4);
    assert(world.highest_at(99, 99) == nullptr);
    assert(world.erase(2, 4, -3));
    assert(world.highest_at(2, -3)->y == 1);
    assert(!world.erase(2, 4, -3));
    assert(world.revision()==inserted_revision+1);
    gamelan::VoxelWorld::Storage snapshot;
    snapshot.emplace(gamelan::VoxelCoord{7, 3, 9}, gamelan::VoxelBlock{7, 3, 9, 4});
    assert(world.assign(snapshot));
    assert(world.size() == 1 && world.highest_at(7, 9)->material == 4);
    world.clear();
    assert(world.empty() && world.highest_at(7, 9) == nullptr);
    // Shape-aware support and collision contracts.
    const gamelan::VoxelBlock cube_block{0,1,0,0,0,0};
    assert(std::abs(gamelan::voxel_surface_height(cube_block,0,0,0)-1.0F)<1.0e-5F);
    assert(gamelan::voxel_overlaps_player(cube_block,0,.2F,0,1.78F,0));
    assert(!gamelan::voxel_overlaps_player(cube_block,0,1.1F,0,1.78F,0));

    const gamelan::VoxelBlock stair{0,1,0,0,1,0};
    assert(std::abs(gamelan::voxel_surface_height(stair,0,-.25F,0)-1.0F)<1.0e-5F);
    assert(std::abs(gamelan::voxel_surface_height(stair,0,.25F,0)-.5F)<1.0e-5F);
    assert(std::abs(gamelan::voxel_player_surface_height(stair,0,.30F,0)-1.0F)<1.0e-5F);
    assert(std::abs(gamelan::voxel_step_height(stair,0,.30F,0)-1.0F)<1.0e-5F);
    const gamelan::VoxelBlock slope_for_step{0,1,0,0,2,0};
    assert(std::abs(gamelan::voxel_step_height(slope_for_step,0,.30F,0)-.20F)<1.0e-5F);
    const gamelan::VoxelBlock rotated_stair{0,1,0,0,1,1};
    assert(std::abs(gamelan::voxel_surface_height(rotated_stair,-.25F,0,0)-1.0F)<1.0e-5F);
    assert(std::abs(gamelan::voxel_surface_height(rotated_stair,.25F,0,0)-.5F)<1.0e-5F);

    const gamelan::VoxelBlock slope{0,1,0,0,2,0};
    assert(std::abs(gamelan::voxel_surface_height(slope,0,-.5F,0)-1.0F)<1.0e-5F);
    assert(std::abs(gamelan::voxel_surface_height(slope,0,.5F,0))<1.0e-5F);
    const gamelan::VoxelBlock corner{0,1,0,0,3,0};
    assert(std::abs(gamelan::voxel_surface_height(corner,-.25F,-.25F,0)-1.0F)<1.0e-5F);
    assert(std::abs(gamelan::voxel_surface_height(corner,.25F,-.25F,0)-.5F)<1.0e-5F);

    const gamelan::VoxelBlock ladder{0,1,0,0,4,0};
    assert(gamelan::voxel_is_climbable(ladder));
    assert(!std::isfinite(gamelan::voxel_surface_height(ladder,0,0,0)));
    const gamelan::VoxelBlock lantern{0,1,0,0,5,0};
    assert(gamelan::voxel_emits_light(lantern));
    assert(std::abs(gamelan::voxel_surface_height(lantern,0,0,0)-.92F)<1.0e-5F);
    assert(!std::isfinite(gamelan::voxel_surface_height(lantern,.3F,0,0)));

    gamelan::VoxelWorld ray_world;
    assert(ray_world.insert({3,2,0,1}));
    const auto hit=gamelan::raycast_voxels(ray_world,{0,1.5F,0,1,0,0},8,flat_terrain);
    assert(hit.hit&&!hit.ground);
    assert((hit.voxel==gamelan::VoxelCoord{3,2,0}));
    assert(hit.has_previous&&(hit.previous==gamelan::VoxelCoord{2,2,0}));
    assert(std::abs(hit.distance-2.5F)<1.0e-4F);
    const auto short_ray=gamelan::raycast_voxels(ray_world,{0,1.5F,0,1,0,0},1,flat_terrain);
    assert(!short_ray.hit);
    const auto ground_hit=gamelan::raycast_voxels(ray_world,{0,0.5F,0,0,-1,0},2,flat_terrain);
    assert(ground_hit.hit&&ground_hit.ground);
    const auto invalid_ray=gamelan::raycast_voxels(ray_world,{0,0,0,0,0,0},2,flat_terrain);
    assert(!invalid_ray.hit);
    gamelan::PhysicsWorld physics;
    assert(physics.initialize());
    const auto floor_body=physics.create_box({0.0F,-0.5F,0.0F},{10.0F,0.5F,10.0F},false);
    const auto falling_body=physics.create_box({0.0F,4.0F,0.0F},{0.5F,0.5F,0.5F},true);
    assert(floor_body!=0&&falling_body!=0);
    for(int i=0;i<180;++i)assert(physics.step(1.0F/60.0F));
    gamelan::PhysicsVector settled{};
    assert(physics.get_position(falling_body,settled));
    assert(settled.y>0.35F&&settled.y<0.8F);
    assert(!physics.step(0.0F));
    assert(physics.remove_body(falling_body));
    assert(!physics.remove_body(falling_body));
    physics.clear_bodies();
    assert(!physics.get_position(floor_body,settled));
    physics.shutdown();
    return 0;
}
