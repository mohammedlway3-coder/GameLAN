#pragma once

#include <cstdint>
#include <memory>

namespace gamelan {

struct PhysicsVector final {
    float x{0.0F};
    float y{0.0F};
    float z{0.0F};
};

using PhysicsBodyHandle = std::uint32_t;

class PhysicsWorld final {
public:
    PhysicsWorld();
    ~PhysicsWorld();
    PhysicsWorld(const PhysicsWorld&) = delete;
    PhysicsWorld& operator=(const PhysicsWorld&) = delete;
    PhysicsWorld(PhysicsWorld&&) noexcept;
    PhysicsWorld& operator=(PhysicsWorld&&) noexcept;

    bool initialize() noexcept;
    void shutdown() noexcept;
    bool initialized() const noexcept;

    PhysicsBodyHandle create_box(PhysicsVector position,
                                 PhysicsVector half_extent,
                                 bool dynamic) noexcept;
    bool remove_body(PhysicsBodyHandle handle) noexcept;
    void clear_bodies() noexcept;
    bool set_linear_velocity(PhysicsBodyHandle handle, PhysicsVector velocity) noexcept;
    bool get_linear_velocity(PhysicsBodyHandle handle, PhysicsVector& velocity) const noexcept;
    bool get_position(PhysicsBodyHandle handle, PhysicsVector& position) const noexcept;
    bool step(float delta_seconds) noexcept;

private:
    struct Impl;
    std::unique_ptr<Impl> impl_;
};

} // namespace gamelan
