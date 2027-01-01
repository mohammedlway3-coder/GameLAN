#include "gamelan/engine_runtime.hpp"

#include <algorithm>
#include <cmath>
#include <stdexcept>

namespace gamelan {

EngineRuntime::EngineRuntime(double fixed_hz,
                             double max_frame_seconds,
                             std::uint32_t max_updates_per_frame)
    : fixed_step_(1.0 / fixed_hz),
      max_frame_seconds_(max_frame_seconds),
      max_updates_per_frame_(max_updates_per_frame) {
    if (!std::isfinite(fixed_hz) || fixed_hz <= 0.0 ||
        !std::isfinite(max_frame_seconds) || max_frame_seconds <= 0.0 ||
        max_updates_per_frame == 0) {
        throw std::invalid_argument("invalid engine timing configuration");
    }
}

FrameStep EngineRuntime::advance(double frame_seconds) {
    if (!std::isfinite(frame_seconds) || frame_seconds < 0.0) {
        frame_seconds = 0.0;
    }

    const double bounded = std::min(frame_seconds, max_frame_seconds_);
    accumulator_ += bounded;

    std::uint32_t updates = 0;
    while (accumulator_ >= fixed_step_ &&
           updates < max_updates_per_frame_) {
        accumulator_ -= fixed_step_;
        ++updates;
    }

    // Drop excess backlog instead of entering a spiral-of-death after stalls.
    if (updates == max_updates_per_frame_ && accumulator_ >= fixed_step_) {
        accumulator_ = std::fmod(accumulator_, fixed_step_);
    }

    return FrameStep{
        updates,
        accumulator_ / fixed_step_,
        bounded
    };
}

void EngineRuntime::reset() noexcept {
    accumulator_ = 0.0;
}

} // namespace gamelan
