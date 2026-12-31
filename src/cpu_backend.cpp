#include "metalweave/engine.hpp"

#include <algorithm>
#include <cmath>
#include <limits>
#include <numeric>
#include <queue>
#include <stdexcept>
#include <memory>

namespace metalweave {

std::size_t Shape2D::elements() const {
  if (cols != 0U && rows > std::numeric_limits<std::size_t>::max() / cols) throw std::overflow_error("shape element count overflow");
  return rows * cols;
}

Array::Array(std::vector<std::size_t> shape): shape_(std::move(shape)) {
  if (shape_.empty()) throw std::invalid_argument("array shape must not be empty");
  std::size_t elements = 1;
  for (const auto dimension : shape_) {
    if (dimension != 0U && elements > std::numeric_limits<std::size_t>::max() / dimension) {
      throw std::overflow_error("array element count overflow");
    }
    elements *= dimension;
  }
  data_.assign(elements, 0.0F);
}

Array::Array(std::vector<std::size_t> shape, std::vector<float> values)
    : shape_(std::move(shape)), data_(std::move(values)) {
  Array expected(shape_);
  if (expected.size() != data_.size()) throw std::invalid_argument("array data does not match shape");
}

float Array::at(const std::size_t index) const {
  if (index >= data_.size()) throw std::out_of_range("array index");
  return data_[index];
}

float& Array::at(const std::size_t index) {
  if (index >= data_.size()) throw std::out_of_range("array index");
  return data_[index];
}

void CpuBackend::check(const Array& input) const {
  if (input.size() > limits_.max_elements) throw std::length_error("array exceeds configured limit");
}

Array CpuBackend::add(const Array& a, const Array& b) const {
  check(a); check(b);
  if (a.shape() != b.shape()) throw std::invalid_argument("add requires equal shapes");
  Array output(a.shape());
  for (std::size_t i = 0; i < a.size(); ++i) output.data()[i] = a.data()[i] + b.data()[i];
  return output;
}

Array CpuBackend::fma(const Array& a, const Array& b, const float scale) const {
  check(a); check(b);
  if (a.shape() != b.shape()) throw std::invalid_argument("fma requires equal shapes");
  Array output(a.shape());
  for (std::size_t i = 0; i < a.size(); ++i) output.data()[i] = std::fma(a.data()[i], b.data()[i], scale);
  return output;
}

Array CpuBackend::matmul(const Array& a, const Array& b) const {
  check(a); check(b);
  if (a.shape().size() != 2U || b.shape().size() != 2U || a.shape()[1] != b.shape()[0]) {
    throw std::invalid_argument("matmul requires compatible rank-2 arrays");
  }
  const std::size_t m = a.shape()[0], k = a.shape()[1], n = b.shape()[1];
  if (m != 0U && n > limits_.max_elements / m) throw std::length_error("matmul output exceeds configured limit");
  Array output({m, n});
  for (std::size_t i = 0; i < m; ++i)
    for (std::size_t p = 0; p < k; ++p) {
      const float left = a.data()[i * k + p];
      for (std::size_t j = 0; j < n; ++j) output.data()[i * n + j] = std::fma(left, b.data()[p * n + j], output.data()[i * n + j]);
    }
  return output;
}

float CpuBackend::reduce_sum(const Array& input) const {
  check(input);
  return std::accumulate(input.data().begin(), input.data().end(), 0.0F);
}

float CpuBackend::reduce_min(const Array& input) const {
  check(input); if (input.size() == 0U) return std::numeric_limits<float>::infinity();
  return *std::min_element(input.data().begin(), input.data().end());
}

float CpuBackend::reduce_max(const Array& input) const {
  check(input); if (input.size() == 0U) return -std::numeric_limits<float>::infinity();
  return *std::max_element(input.data().begin(), input.data().end());
}

Array CpuBackend::scan_exclusive(const Array& input) const {
  check(input); Array output(input.shape()); float running = 0.0F;
  for (std::size_t i = 0; i < input.size(); ++i) { output.data()[i] = running; running += input.data()[i]; }
  return output;
}

Array CpuBackend::sort(const Array& input) const {
  check(input); Array output(input.shape()); output.data() = input.data();
  std::sort(output.data().begin(), output.data().end()); return output;
}

std::size_t ExecutionGraph::add(GraphNode node) {
  if (!node.operation || nodes_.size() >= limits_.max_graph_nodes) throw std::invalid_argument("invalid or oversized graph");
  for (const auto dependency : node.dependencies) if (dependency >= nodes_.size()) throw std::out_of_range("graph dependency");
  nodes_.push_back(std::move(node)); return nodes_.size() - 1U;
}

std::vector<std::size_t> ExecutionGraph::topological_order() const {
  std::vector<std::size_t> indegree(nodes_.size(), 0U); std::vector<std::vector<std::size_t>> edges(nodes_.size());
  for (std::size_t i = 0; i < nodes_.size(); ++i) for (const auto dep : nodes_[i].dependencies) { ++indegree[i]; edges[dep].push_back(i); }
  std::queue<std::size_t> ready; for (std::size_t i = 0; i < indegree.size(); ++i) if (indegree[i] == 0U) ready.push(i);
  std::vector<std::size_t> order;
  while (!ready.empty()) { const auto current = ready.front(); ready.pop(); order.push_back(current); for (const auto next : edges[current]) if (--indegree[next] == 0U) ready.push(next); }
  if (order.size() != nodes_.size()) throw std::logic_error("execution graph contains a cycle");
  return order;
}

Array ExecutionGraph::execute(const CpuBackend&) const {
  const auto order = topological_order(); std::vector<std::unique_ptr<Array>> results(nodes_.size());
  std::vector<bool> has_child(nodes_.size(), false);
  for (const auto& node : nodes_) for (const auto dep : node.dependencies) has_child[dep] = true;
  for (const auto index : order) {
    std::vector<Array> dependencies; for (const auto dep : nodes_[index].dependencies) { if (!results.at(dep)) throw std::logic_error("graph dependency not ready"); dependencies.push_back(*results.at(dep)); }
    results[index] = std::make_unique<Array>(nodes_[index].operation(dependencies));
  }
  std::size_t output = nodes_.size();
  for (std::size_t i = 0; i < has_child.size(); ++i) if (!has_child[i]) { if (output != nodes_.size()) throw std::logic_error("graph has multiple terminal outputs"); output = i; }
  if (output == nodes_.size() || !results[output]) throw std::logic_error("cannot execute empty graph");
  return *results[output];
}

}  // namespace metalweave
