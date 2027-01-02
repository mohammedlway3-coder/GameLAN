#pragma once

#include <array>
#include <cstddef>
#include <string_view>

namespace gamelan {

struct MaterialProperties final {
    std::string_view name;
    std::array<float, 3> base_color;
    float roughness;
    float metallic;
    float ambient_occlusion;
};

class BlockMaterialLibrary final {
public:
    static constexpr std::size_t count() noexcept { return 5; }
    static const MaterialProperties& get(int index) noexcept;
    static bool valid(const MaterialProperties& material) noexcept;
};

} // namespace gamelan
