#include "gamelan/physics_world.hpp"

#include <Jolt/Jolt.h>
#include <Jolt/RegisterTypes.h>
#include <Jolt/Core/Factory.h>
#include <Jolt/Core/JobSystemThreadPool.h>
#include <Jolt/Core/TempAllocator.h>
#include <Jolt/Physics/Body/BodyCreationSettings.h>
#include <Jolt/Physics/Collision/Shape/BoxShape.h>
#include <Jolt/Physics/PhysicsSystem.h>

#include <algorithm>
#include <cmath>
#include <mutex>
#include <thread>
#include <unordered_map>

namespace gamelan {
namespace {
namespace Layers {
constexpr JPH::ObjectLayer non_moving = 0;
constexpr JPH::ObjectLayer moving = 1;
}

class BroadPhaseLayers final : public JPH::BroadPhaseLayerInterface {
public:
    BroadPhaseLayers()
        : mapping_{JPH::BroadPhaseLayer(0), JPH::BroadPhaseLayer(1)} {}
    JPH::uint GetNumBroadPhaseLayers() const override { return 2; }
    JPH::BroadPhaseLayer GetBroadPhaseLayer(JPH::ObjectLayer layer) const override {
        return mapping_[std::min<JPH::ObjectLayer>(layer, 1)];
    }
private:
    JPH::BroadPhaseLayer mapping_[2];
};

class ObjectVsBroadPhase final : public JPH::ObjectVsBroadPhaseLayerFilter {
public:
    bool ShouldCollide(JPH::ObjectLayer layer, JPH::BroadPhaseLayer broad) const override {
        return layer == Layers::moving || broad == JPH::BroadPhaseLayer(1);
    }
};

class ObjectLayerPair final : public JPH::ObjectLayerPairFilter {
public:
    bool ShouldCollide(JPH::ObjectLayer a, JPH::ObjectLayer b) const override {
        return a == Layers::moving || b == Layers::moving;
    }
};

void register_jolt_once() {
    static std::once_flag registration;
    std::call_once(registration, [] {
        JPH::RegisterDefaultAllocator();
        JPH::Factory::sInstance = new JPH::Factory();
        JPH::RegisterTypes();
    });
}

bool finite_vector(PhysicsVector v) noexcept {
    return std::isfinite(v.x) && std::isfinite(v.y) && std::isfinite(v.z);
}
}

struct PhysicsWorld::Impl final {
    BroadPhaseLayers broad_phase;
    ObjectVsBroadPhase object_vs_broad_phase;
    ObjectLayerPair object_layer_pair;
    std::unique_ptr<JPH::PhysicsSystem> physics;
    std::unique_ptr<JPH::TempAllocatorImpl> temporary_allocator;
    std::unique_ptr<JPH::JobSystemThreadPool> jobs;
    JPH::BodyInterface* bodies{nullptr};
    std::unordered_map<PhysicsBodyHandle, JPH::BodyID> handles;
    PhysicsBodyHandle next_handle{1};
    bool ready{false};

    bool start() noexcept {
        if (ready) return true;
        register_jolt_once();
        constexpr JPH::uint max_bodies = 4096;
        constexpr JPH::uint max_body_pairs = 8192;
        constexpr JPH::uint max_contact_constraints = 4096;
        temporary_allocator = std::make_unique<JPH::TempAllocatorImpl>(4 * 1024 * 1024);
        jobs = std::make_unique<JPH::JobSystemThreadPool>(
            JPH::cMaxPhysicsJobs, JPH::cMaxPhysicsBarriers, 2);
        physics = std::make_unique<JPH::PhysicsSystem>();
        physics->Init(max_bodies, 0, max_body_pairs, max_contact_constraints,
                      broad_phase, object_vs_broad_phase, object_layer_pair);
        physics->SetGravity(JPH::Vec3(0.0F, -19.0F, 0.0F));
        bodies = &physics->GetBodyInterface();
        ready = true;
        return true;
    }

    void stop() noexcept {
        clear();
        bodies = nullptr;
        physics.reset();
        jobs.reset();
        temporary_allocator.reset();
        ready = false;
    }

    void clear() noexcept {
        if (!ready || bodies == nullptr) {
            handles.clear();
            return;
        }
        for (const auto& entry : handles) {
            bodies->RemoveBody(entry.second);
            bodies->DestroyBody(entry.second);
        }
        handles.clear();
    }
};

PhysicsWorld::PhysicsWorld() = default;
PhysicsWorld::~PhysicsWorld() { shutdown(); }
PhysicsWorld::PhysicsWorld(PhysicsWorld&&) noexcept = default;
PhysicsWorld& PhysicsWorld::operator=(PhysicsWorld&&) noexcept = default;

bool PhysicsWorld::initialize() noexcept {
    if (!impl_) impl_ = std::make_unique<Impl>();
    return impl_->start();
}
void PhysicsWorld::shutdown() noexcept {
    if (impl_) {
        impl_->stop();
        impl_.reset();
    }
}
bool PhysicsWorld::initialized() const noexcept { return impl_ && impl_->ready; }

PhysicsBodyHandle PhysicsWorld::create_box(PhysicsVector position,
                                           PhysicsVector half_extent,
                                           bool dynamic) noexcept {
    if (!initialize() || !finite_vector(position) || !finite_vector(half_extent) ||
        half_extent.x <= 0.0F || half_extent.y <= 0.0F || half_extent.z <= 0.0F) return 0;
    JPH::ShapeRefC shape = new JPH::BoxShape(JPH::Vec3(half_extent.x, half_extent.y, half_extent.z));
    const JPH::EMotionType motion = dynamic ? JPH::EMotionType::Dynamic : JPH::EMotionType::Static;
    const JPH::ObjectLayer layer = dynamic ? Layers::moving : Layers::non_moving;
    JPH::BodyCreationSettings settings(shape,
        JPH::RVec3(position.x, position.y, position.z), JPH::Quat::sIdentity(), motion, layer);
    settings.mFriction = 0.85F;
    if (dynamic) {
        settings.mAllowSleeping = false;
        settings.mAllowedDOFs = JPH::EAllowedDOFs::TranslationX |
                                JPH::EAllowedDOFs::TranslationY |
                                JPH::EAllowedDOFs::TranslationZ;
    }
    const JPH::BodyID body = impl_->bodies->CreateAndAddBody(
        settings, dynamic ? JPH::EActivation::Activate : JPH::EActivation::DontActivate);
    if (body.IsInvalid()) return 0;
    PhysicsBodyHandle handle = impl_->next_handle++;
    if (handle == 0) handle = impl_->next_handle++;
    impl_->handles.emplace(handle, body);
    return handle;
}

bool PhysicsWorld::remove_body(PhysicsBodyHandle handle) noexcept {
    if (!initialized() || handle == 0) return false;
    const auto it = impl_->handles.find(handle);
    if (it == impl_->handles.end()) return false;
    impl_->bodies->RemoveBody(it->second);
    impl_->bodies->DestroyBody(it->second);
    impl_->handles.erase(it);
    return true;
}

void PhysicsWorld::clear_bodies() noexcept {
    if (impl_) impl_->clear();
}

bool PhysicsWorld::set_linear_velocity(PhysicsBodyHandle handle, PhysicsVector velocity) noexcept {
    if (!initialized() || !finite_vector(velocity)) return false;
    const auto it = impl_->handles.find(handle);
    if (it == impl_->handles.end()) return false;
    impl_->bodies->SetLinearVelocity(it->second, JPH::Vec3(velocity.x, velocity.y, velocity.z));
    return true;
}

bool PhysicsWorld::get_linear_velocity(PhysicsBodyHandle handle, PhysicsVector& velocity) const noexcept {
    if (!initialized()) return false;
    const auto it = impl_->handles.find(handle);
    if (it == impl_->handles.end()) return false;
    const JPH::Vec3 value = impl_->bodies->GetLinearVelocity(it->second);
    velocity = {value.GetX(), value.GetY(), value.GetZ()};
    return true;
}

bool PhysicsWorld::get_position(PhysicsBodyHandle handle, PhysicsVector& position) const noexcept {
    if (!initialized()) return false;
    const auto it = impl_->handles.find(handle);
    if (it == impl_->handles.end()) return false;
    const JPH::RVec3 value = impl_->bodies->GetPosition(it->second);
    position = {static_cast<float>(value.GetX()), static_cast<float>(value.GetY()),
                static_cast<float>(value.GetZ())};
    return true;
}

bool PhysicsWorld::step(float delta_seconds) noexcept {
    if (!initialized() || !std::isfinite(delta_seconds) ||
        delta_seconds <= 0.0F || delta_seconds > 0.25F) return false;
    const JPH::EPhysicsUpdateError result =
        impl_->physics->Update(delta_seconds, 1, impl_->temporary_allocator.get(), impl_->jobs.get());
    return result == JPH::EPhysicsUpdateError::None;
}

} // namespace gamelan
