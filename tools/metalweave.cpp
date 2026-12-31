#include "metalweave/engine.hpp"

#include <chrono>
#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <random>
#include <sstream>
#include <stdexcept>

using namespace metalweave;
using Clock = std::chrono::steady_clock;

static Array random_array(const std::vector<std::size_t>& shape, std::mt19937& rng) {
  Array result(shape); std::uniform_real_distribution<float> values(-1.0F, 1.0F);
  for (auto& value : result.data()) value = values(rng); return result;
}
static void require(const bool condition, const char* message) { if (!condition) throw std::runtime_error(message); }
template <typename Function>
static void expect_throw(Function&& function, const char* message) {
  try { function(); } catch (const std::exception&) { return; }
  throw std::runtime_error(message);
}
static void expect_close(const Array& actual, const Array& expected, const float tolerance) {
  require(actual.shape() == expected.shape(), "shape mismatch");
  for (std::size_t i = 0; i < actual.size(); ++i) require(std::fabs(actual.data()[i] - expected.data()[i]) <= tolerance, "numeric mismatch");
}

static void tests() {
  CpuBackend cpu; std::mt19937 rng(42U); auto a = random_array({3, 5}, rng); auto b = random_array({5, 4}, rng); auto c = cpu.matmul(a, b);
  require(c.shape() == std::vector<std::size_t>({3, 4}), "matmul shape"); require(Array({0}).size() == 0U, "empty array");
  auto known = cpu.matmul(Array({2, 3}, {1, 2, 3, 4, 5, 6}), Array({3, 2}, {7, 8, 9, 10, 11, 12}));
  require(known.data() == std::vector<float>({58, 64, 139, 154}), "matmul values");
  auto scan = cpu.scan_exclusive(Array({5}, {1, 2, 3, 4, 5})); require(scan.data() == std::vector<float>({0, 1, 3, 6, 10}), "scan");
  auto sorted = cpu.sort(Array({6}, {2, -1, 2, 0, 9, -3})); require(sorted.data() == std::vector<float>({-3, -1, 0, 2, 2, 9}), "sort");
  expect_throw([&] { (void)cpu.add(Array({2}), Array({3})); }, "shape validation");
  expect_throw([&] { (void)cpu.matmul(Array({2, 3}), Array({2, 2})); }, "matmul validation");
  expect_throw([&] { (void)Array({std::numeric_limits<std::size_t>::max(), 2}); }, "shape overflow");
  ExecutionGraph graph; const auto first = graph.add({"add", {}, [&](const std::vector<Array>&) { return cpu.add(a, a); }}); graph.add({"fma", {first}, [&](const std::vector<Array>& deps) { return cpu.fma(deps[0], deps[0], 1.0F); }}); expect_close(graph.execute(cpu), cpu.fma(cpu.add(a, a), cpu.add(a, a), 1.0F), 1e-6F);
#ifdef METALWEAVE_METAL
  MetalBackend metal;
  if (!metal.available()) { std::cout << "metal: SKIP device or runtime shader library unavailable\n"; return; }
  const auto info = metal.device_info();
  auto gpu_add = metal.add(a, a);
  expect_close(gpu_add, cpu.add(a, a), 1e-5F);
  auto gpu_matmul = metal.matmul_tiled(a, b);
  expect_close(gpu_matmul, c, 2e-3F);
  auto irregular_a = random_array({17, 19}, rng); auto irregular_b = random_array({19, 23}, rng);
  expect_close(metal.matmul_tiled(irregular_a, irregular_b), cpu.matmul(irregular_a, irregular_b), 2e-3F);
  require(std::fabs(metal.reduce_sum(a) - cpu.reduce_sum(a)) <= 1e-4F, "GPU reduction mismatch");
  std::cout << "metal: PASS device=" << info.name << " threads=" << info.max_threads_per_threadgroup << " threadgroup_memory=" << info.max_threadgroup_memory << "\n";
#endif
  std::cout << "tests: PASS\n";
}

static void demo() {
  CpuBackend cpu; std::mt19937 rng(7U); auto a = random_array({127, 193}, rng); auto b = random_array({193, 241}, rng); auto start = Clock::now(); auto c = cpu.matmul(a, b); auto elapsed = std::chrono::duration<double, std::milli>(Clock::now() - start).count(); std::cout << "{\"backend\":\"cpu-reference\",\"shape\":[127,241],\"ms\":" << std::fixed << std::setprecision(3) << elapsed << ",\"checksum\":" << cpu.reduce_sum(c) << "}\n";
}

static double percentile(std::vector<double> values, const double fraction) {
  std::sort(values.begin(), values.end());
  const double position = fraction * static_cast<double>(values.size() - 1U);
  const auto lower = static_cast<std::size_t>(position);
  const auto upper = std::min(lower + 1U, values.size() - 1U);
  return values[lower] + (values[upper] - values[lower]) * (position - static_cast<double>(lower));
}

static std::vector<double> benchmark_cpu(const CpuBackend& cpu, const Array& a, const Array& b) {
  for (int i = 0; i < 2; ++i) (void)cpu.matmul(a, b);
  std::vector<double> samples;
  for (int i = 0; i < 9; ++i) { const auto start = Clock::now(); auto c = cpu.matmul(a, b); (void)c; samples.push_back(std::chrono::duration<double, std::milli>(Clock::now() - start).count()); }
  return samples;
}

template <typename Function>
static std::vector<double> benchmark_scalar(Function&& function) {
  for (int i = 0; i < 2; ++i) (void)function();
  std::vector<double> samples;
  for (int i = 0; i < 9; ++i) { const auto start = Clock::now(); (void)function(); samples.push_back(std::chrono::duration<double, std::milli>(Clock::now() - start).count()); }
  return samples;
}

static void benchmark() {
  CpuBackend cpu; std::mt19937 rng(2026U); auto a = random_array({127, 193}, rng); auto b = random_array({193, 241}, rng); auto cpu_samples = benchmark_cpu(cpu, a, b);
  std::cout << "{\"workload\":\"matmul_127x193x241\",\"seed\":2026,\"warmups\":2,\"repetitions\":9,\"timing\":\"synchronous end-to-end call including output allocation\",\"results\":[{\"backend\":\"cpu-reference\",\"p50_ms\":" << percentile(cpu_samples, 0.50) << ",\"p95_ms\":" << percentile(cpu_samples, 0.95);
  auto reduction_input = random_array({1U << 20U}, rng);
  auto cpu_reduction = benchmark_scalar([&] { return cpu.reduce_sum(reduction_input); });
#ifdef METALWEAVE_METAL
  MetalBackend metal;
  if (metal.available()) {
    for (int i = 0; i < 2; ++i) (void)metal.matmul_tiled(a, b);
    std::vector<double> gpu_samples;
    for (int i = 0; i < 9; ++i) { const auto start = Clock::now(); auto c = metal.matmul_tiled(a, b); (void)c; gpu_samples.push_back(std::chrono::duration<double, std::milli>(Clock::now() - start).count()); }
    std::cout << "},{\"backend\":\"metal-tiled\",\"device\":\"" << metal.device_info().name << "\",\"p50_ms\":" << percentile(gpu_samples, 0.50) << ",\"p95_ms\":" << percentile(gpu_samples, 0.95);
  }
#endif
  std::cout << "}],\"reduction_1048576\":{\"results\":[{\"backend\":\"cpu-reference\",\"p50_ms\":" << percentile(cpu_reduction, 0.50) << ",\"p95_ms\":" << percentile(cpu_reduction, 0.95);
#ifdef METALWEAVE_METAL
  if (metal.available()) {
    auto gpu_reduction = benchmark_scalar([&] { return metal.reduce_sum(reduction_input); });
    std::cout << "},{\"backend\":\"metal-hierarchical\",\"device\":\"" << metal.device_info().name << "\",\"p50_ms\":" << percentile(gpu_reduction, 0.50) << ",\"p95_ms\":" << percentile(gpu_reduction, 0.95);
  }
#endif
  std::cout << "}]}}\n";
}

int main(int argc, char** argv) {
  try { if (argc > 1 && std::string(argv[1]) == "--test") tests(); else if (argc > 1 && std::string(argv[1]) == "--benchmark") benchmark(); else demo(); return 0; }
  catch (const std::exception& error) { std::cerr << "error: " << error.what() << '\n'; return 1; }
}
