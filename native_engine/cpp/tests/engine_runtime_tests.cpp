#include "gamelan/engine_runtime.hpp"
#include "gamelan/material.hpp"
#include "gamelan/voxel_world.hpp"

#include <cassert>
#include <cmath>
#include <stdexcept>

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
    assert(world.insert({2, 1, -3, 0}));
    assert(world.insert({2, 4, -3, 2}));
    assert(world.insert({-5, 2, 8, 1}));
    assert(!world.insert({2, 4, -3, 3}));
    assert(world.size() == 3);
    assert(world.find(2, 1, -3) != nullptr);
    assert(world.find(2, 4, -3)->material == 2);
    assert(world.highest_at(2, -3)->y == 4);
    assert(world.highest_at(99, 99) == nullptr);
    assert(world.erase(2, 4, -3));
    assert(world.highest_at(2, -3)->y == 1);
    assert(!world.erase(2, 4, -3));
    gamelan::VoxelWorld::Storage snapshot;
    snapshot.emplace(gamelan::VoxelCoord{7, 3, 9}, gamelan::VoxelBlock{7, 3, 9, 4});
    assert(world.assign(snapshot));
    assert(world.size() == 1 && world.highest_at(7, 9)->material == 4);
    world.clear();
    assert(world.empty() && world.highest_at(7, 9) == nullptr);
    return 0;
}
