#pragma once

#include <cstddef>
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

namespace metalweave {

struct Shape2D {
  std::size_t rows{};
  std::size_t cols{};
  [[nodiscard]] std::size_t elements() const;
};

class Array {
 public:
  explicit Array(std::vector<std::size_t> shape);
  Array(std::vector<std::size_t> shape, std::vector<float> values);
  [[nodiscard]] const std::vector<std::size_t>& shape() const { return shape_; }
  [[nodiscard]] const std::vector<float>& data() const { return data_; }
  [[nodiscard]] std::vector<float>& data() { return data_; }
  [[nodiscard]] std::size_t size() const { return data_.size(); }
  [[nodiscard]] float at(std::size_t index) const;
  float& at(std::size_t index);

 private:
  std::vector<std::size_t> shape_;
  std::vector<float> data_;
};

struct Limits {
  std::size_t max_elements{16U * 1024U * 1024U};
  std::size_t max_graph_nodes{256};
};

class CpuBackend {
 public:
  explicit CpuBackend(Limits limits = {}): limits_(limits) {}
  [[nodiscard]] Array add(const Array& a, const Array& b) const;
  [[nodiscard]] Array fma(const Array& a, const Array& b, float scale) const;
  [[nodiscard]] Array matmul(const Array& a, const Array& b) const;
  [[nodiscard]] float reduce_sum(const Array& input) const;
  [[nodiscard]] float reduce_min(const Array& input) const;
  [[nodiscard]] float reduce_max(const Array& input) const;
  [[nodiscard]] Array scan_exclusive(const Array& input) const;
  [[nodiscard]] Array sort(const Array& input) const;

 private:
  Limits limits_;
  void check(const Array& input) const;
};

struct GraphNode {
  std::string name;
  std::vector<std::size_t> dependencies;
  std::function<Array(const std::vector<Array>&)> operation;
};

class ExecutionGraph {
 public:
  explicit ExecutionGraph(Limits limits = {}): limits_(limits) {}
  std::size_t add(GraphNode node);
  [[nodiscard]] std::vector<std::size_t> topological_order() const;
  [[nodiscard]] Array execute(const std::vector<Array>& inputs, const CpuBackend& backend) const;

 private:
  Limits limits_;
  std::vector<GraphNode> nodes_;
};

struct MetalDeviceInfo {
  std::string name;
  std::size_t max_threads_per_threadgroup{};
  std::size_t max_threadgroup_memory{};
  std::size_t thread_execution_width{};
};

class MetalBackend {
 public:
  struct Impl;
  MetalBackend();
  ~MetalBackend();
  MetalBackend(const MetalBackend&) = delete;
  MetalBackend& operator=(const MetalBackend&) = delete;
  [[nodiscard]] bool available() const;
  [[nodiscard]] MetalDeviceInfo device_info() const;
  [[nodiscard]] Array add(const Array& a, const Array& b) const;
  [[nodiscard]] Array matmul_tiled(const Array& a, const Array& b) const;
  [[nodiscard]] float reduce_sum(const Array& input) const;

 private:
  Impl* impl_;
};

}  // namespace metalweave
