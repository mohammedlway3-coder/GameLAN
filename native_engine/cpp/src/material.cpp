#include "gamelan/material.hpp"

#include <algorithm>
#include <cmath>

namespace gamelan {
namespace {
constexpr std::array<MaterialProperties, BlockMaterialLibrary::count()> materials{{
    {"blue glazed ceramic", {0.22F, 0.58F, 0.91F}, 0.28F, 0.08F, 1.0F},
    {"red painted wood",    {0.95F, 0.34F, 0.24F}, 0.78F, 0.00F, 1.0F},
    {"gold metal",          {0.98F, 0.72F, 0.22F}, 0.24F, 0.82F, 1.0F},
    {"green stone",         {0.28F, 0.78F, 0.48F}, 0.88F, 0.00F, 1.0F},
    {"purple crystal",      {0.68F, 0.43F, 0.92F}, 0.18F, 0.12F, 1.0F}
}};
}

const MaterialProperties& BlockMaterialLibrary::get(int index) noexcept {
    const auto safe = std::clamp(index, 0, static_cast<int>(materials.size()) - 1);
    return materials[static_cast<std::size_t>(safe)];
}

bool BlockMaterialLibrary::valid(const MaterialProperties& material) noexcept {
    const auto finite = [](float value) { return std::isfinite(value); };
    return !material.name.empty()
        && finite(material.roughness) && material.roughness >= 0.04F && material.roughness <= 1.0F
        && finite(material.metallic) && material.metallic >= 0.0F && material.metallic <= 1.0F
        && finite(material.ambient_occlusion) && material.ambient_occlusion >= 0.0F && material.ambient_occlusion <= 1.0F
        && std::all_of(material.base_color.begin(), material.base_color.end(),
                       [&](float component) { return finite(component) && component >= 0.0F && component <= 1.0F; });
}

} // namespace gamelan
