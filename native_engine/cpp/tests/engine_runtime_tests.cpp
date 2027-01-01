#include "gamelan/engine_runtime.hpp"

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
    try {
        gamelan::EngineRuntime bad(0.0);
    } catch (const std::invalid_argument&) {
        rejected = true;
    }
    assert(rejected);
    return 0;
}
