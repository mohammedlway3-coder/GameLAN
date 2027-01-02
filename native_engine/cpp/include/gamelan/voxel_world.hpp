#pragma once

#include <cstddef>
#include <cstdint>
#include <unordered_map>
#include <set>

namespace gamelan {

struct VoxelCoord final {
    int x = 0;
    int y = 0;
    int z = 0;
    friend bool operator==(const VoxelCoord&, const VoxelCoord&) = default;
};

struct VoxelCoordHash final {
    std::size_t operator()(const VoxelCoord& value) const noexcept;
};

struct VoxelBlock final {
    int x = 0;
    int y = 0;
    int z = 0;
    int material = 0;
};

class VoxelWorld final {
public:
    using Storage = std::unordered_map<VoxelCoord, VoxelBlock, VoxelCoordHash>;

    bool insert(VoxelBlock block);
    bool erase(int x, int y, int z) noexcept;
    const VoxelBlock* find(int x, int y, int z) const noexcept;
    VoxelBlock* find(int x, int y, int z) noexcept;
    const VoxelBlock* highest_at(int x, int z) const noexcept;
    void clear() noexcept;
    void reserve(std::size_t count);
    std::size_t size() const noexcept;
    bool empty() const noexcept;
    const Storage& entries() const noexcept;
    bool assign(const Storage& entries);

private:
    struct ColumnCoord final { int x; int z; friend bool operator==(const ColumnCoord&, const ColumnCoord&) = default; };\n    struct ColumnHash final { std::size_t operator()(const ColumnCoord& c) const noexcept; };\n    Storage blocks_;\n    std::unordered_map<ColumnCoord, std::set<int>, ColumnHash> columns_;
};

} // namespace gamelan
