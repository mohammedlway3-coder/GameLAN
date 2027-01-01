#pragma once

#include <cstdint>

namespace gamelan {

struct FrameStep {
    std::uint32_t fixed_updates;
    double interpolation;
    double frame_seconds;
};

class EngineRuntime final {
public:
    explicit EngineRuntime(double fixed_hz = 60.0,
                           double max_frame_seconds = 0.25,
                           std::uint32_t max_updates_per_frame = 5);

    FrameStep advance(double frame_seconds);
    void reset() noexcept;

private:
    double fixed_step_;
    double max_frame_seconds_;
    std::uint32_t max_updates_per_frame_;
    double accumulator_{0.0};
};

} // namespace gamelan
