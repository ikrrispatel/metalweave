#include "metalweave/engine.hpp"

#ifdef METALWEAVE_METAL
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <cmath>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <numeric>
#include <limits>
#include <stdexcept>

namespace metalweave {
struct MetalBackend::Impl { id<MTLDevice> device{}; id<MTLCommandQueue> queue{}; id<MTLLibrary> library{}; id<MTLComputePipelineState> add_pipeline{}; id<MTLComputePipelineState> matmul_pipeline{}; id<MTLComputePipelineState> reduce_pipeline{}; Limits limits{}; };
static id<MTLComputePipelineState> pipeline(MetalBackend::Impl* impl, NSString* name);

MetalBackend::MetalBackend(const Limits limits): impl_(new Impl{}) {
  impl_->limits = limits;
  impl_->device = MTLCreateSystemDefaultDevice();
  if (impl_->device == nil) return;
  impl_->queue = [impl_->device newCommandQueue];
  NSError* error = nil;
  const char* configured_path = std::getenv("METALWEAVE_KERNEL_PATH");
  NSString* path = [NSString stringWithUTF8String:configured_path == nullptr ? "kernels/metalweave.metal" : configured_path];
  NSString* source = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&error];
  if (source != nil) impl_->library = [impl_->device newLibraryWithSource:source options:nil error:&error];
  if (impl_->device == nil) std::cerr << "MetalWeave: no system Metal device\n";
  if (source == nil) std::cerr << "MetalWeave: could not load kernel source\n";
  if (impl_->library == nil) std::cerr << "MetalWeave: runtime MSL compilation failed: " << (error.localizedDescription.UTF8String == nullptr ? "unknown" : error.localizedDescription.UTF8String) << '\n';
  if (impl_->library != nil) {
    impl_->add_pipeline = pipeline(impl_, @"elementwise_add");
    impl_->matmul_pipeline = pipeline(impl_, @"matmul_tiled");
    impl_->reduce_pipeline = pipeline(impl_, @"reduce_sum");
    if (impl_->reduce_pipeline.maxTotalThreadsPerThreadgroup < 256U) throw std::runtime_error("Metal device cannot support the reduction threadgroup contract");
  }
}
MetalBackend::~MetalBackend() { delete impl_; }
bool MetalBackend::available() const { return impl_->device != nil && impl_->queue != nil && impl_->library != nil; }
MetalDeviceInfo MetalBackend::device_info() const {
  if (!available()) return {};
  MTLSize max = impl_->device.maxThreadsPerThreadgroup;
  NSError* error = nil; id<MTLFunction> fn = [impl_->library newFunctionWithName:@"elementwise_add"]; id<MTLComputePipelineState> state = fn == nil ? nil : [impl_->device newComputePipelineStateWithFunction:fn error:&error];
  const std::size_t width = state == nil ? 0U : static_cast<std::size_t>(state.threadExecutionWidth);
  return {std::string(impl_->device.name.UTF8String), max.width * max.height * max.depth, static_cast<std::size_t>(impl_->device.maxThreadgroupMemoryLength), width};
}

static id<MTLComputePipelineState> pipeline(MetalBackend::Impl* impl, NSString* name) {
  id<MTLFunction> fn = [impl->library newFunctionWithName:name]; if (fn == nil) throw std::runtime_error("Metal kernel function not found"); NSError* error = nil;
  id<MTLComputePipelineState> state = [impl->device newComputePipelineStateWithFunction:fn error:&error];
  if (state == nil) throw std::runtime_error(error.localizedDescription.UTF8String == nullptr ? "Metal pipeline creation failed" : error.localizedDescription.UTF8String);
  return state;
}
static id<MTLBuffer> buffer(MetalBackend::Impl* impl, const std::vector<float>& values) {
  id<MTLBuffer> result = [impl->device newBufferWithBytes:values.data() length:values.size() * sizeof(float) options:MTLResourceStorageModeShared];
  if (result == nil) throw std::runtime_error("Metal buffer allocation failed");
  return result;
}
static void wait(id<MTLCommandBuffer> command) {
  if (command == nil) throw std::runtime_error("Metal command buffer creation failed");
  [command commit]; [command waitUntilCompleted];
  if (command.status == MTLCommandBufferStatusError) {
    const char* message = command.error.localizedDescription.UTF8String;
    throw std::runtime_error(message == nullptr ? "Metal command buffer failed" : message);
  }
}

Array MetalBackend::add(const Array& a, const Array& b) const {
  if (!available() || a.shape() != b.shape()) throw std::invalid_argument("Metal add unavailable or shapes differ");
  if (a.size() > impl_->limits.max_elements || a.size() > std::numeric_limits<uint32_t>::max()) throw std::length_error("Metal element count exceeds configured limit");
  auto state = impl_->add_pipeline; auto ba = buffer(impl_, a.data()), bb = buffer(impl_, b.data()); std::vector<float> zeros(a.size()); auto bo = buffer(impl_, zeros); uint32_t count = static_cast<uint32_t>(a.size());
  auto command = [impl_->queue commandBuffer]; auto encoder = [command computeCommandEncoder]; [encoder setComputePipelineState:state]; [encoder setBuffer:ba offset:0 atIndex:0]; [encoder setBuffer:bb offset:0 atIndex:1]; [encoder setBuffer:bo offset:0 atIndex:2]; [encoder setBytes:&count length:sizeof(count) atIndex:3]; MTLSize grid = MTLSizeMake(a.size(), 1, 1), group = MTLSizeMake(std::min<std::size_t>(state.maxTotalThreadsPerThreadgroup, 256U), 1, 1); [encoder dispatchThreads:grid threadsPerThreadgroup:group]; [encoder endEncoding]; wait(command);
  const float* result = static_cast<const float*>(bo.contents); return Array(a.shape(), std::vector<float>(result, result + a.size()));
}

Array MetalBackend::matmul_tiled(const Array& a, const Array& b) const {
  if (!available() || a.shape().size() != 2U || b.shape().size() != 2U || a.shape()[1] != b.shape()[0]) throw std::invalid_argument("Metal matmul unavailable or shapes differ");
  if (a.shape()[0] > std::numeric_limits<uint32_t>::max() || a.shape()[1] > std::numeric_limits<uint32_t>::max() || b.shape()[1] > std::numeric_limits<uint32_t>::max()) throw std::length_error("Metal matrix dimension exceeds uint32 dispatch contract");
  if (a.size() > impl_->limits.max_elements || b.size() > impl_->limits.max_elements || (a.shape()[0] != 0U && b.shape()[1] > impl_->limits.max_elements / a.shape()[0])) throw std::length_error("Metal matrix exceeds configured limit");
  if (a.size() > std::numeric_limits<uint32_t>::max() || b.size() > std::numeric_limits<uint32_t>::max() || (a.shape()[0] != 0U && b.shape()[1] > std::numeric_limits<uint32_t>::max() / a.shape()[0])) throw std::length_error("Metal matrix index range exceeds uint32 kernel contract");
  const uint32_t m = static_cast<uint32_t>(a.shape()[0]), k = static_cast<uint32_t>(a.shape()[1]), n = static_cast<uint32_t>(b.shape()[1]); std::vector<float> zeros(static_cast<std::size_t>(m) * n); auto ba = buffer(impl_, a.data()), bb = buffer(impl_, b.data()), bo = buffer(impl_, zeros); auto state = impl_->matmul_pipeline; auto command = [impl_->queue commandBuffer]; auto encoder = [command computeCommandEncoder]; [encoder setComputePipelineState:state]; [encoder setBuffer:ba offset:0 atIndex:0]; [encoder setBuffer:bb offset:0 atIndex:1]; [encoder setBuffer:bo offset:0 atIndex:2]; [encoder setBytes:&m length:4 atIndex:3]; [encoder setBytes:&k length:4 atIndex:4]; [encoder setBytes:&n length:4 atIndex:5]; [encoder setThreadgroupMemoryLength:16U * 16U * sizeof(float) atIndex:0]; [encoder setThreadgroupMemoryLength:16U * 16U * sizeof(float) atIndex:1]; MTLSize groups = MTLSizeMake((n + 15U) / 16U, (m + 15U) / 16U, 1), group = MTLSizeMake(16, 16, 1); [encoder dispatchThreadgroups:groups threadsPerThreadgroup:group]; [encoder endEncoding]; wait(command); const float* result = static_cast<const float*>(bo.contents); return Array({m, n}, std::vector<float>(result, result + static_cast<std::size_t>(m) * n));
}

float MetalBackend::reduce_sum(const Array& input) const {
  if (!available()) throw std::runtime_error("Metal unavailable");
  if (input.size() == 0U) return 0.0F;
  if (input.size() > impl_->limits.max_elements || input.size() > std::numeric_limits<uint32_t>::max()) throw std::length_error("Metal element count exceeds configured limit");
  const uint32_t count = static_cast<uint32_t>(input.size());
  const uint32_t groups = static_cast<uint32_t>((input.size() + 255U) / 256U);
  std::vector<float> partials(groups); auto bi = buffer(impl_, input.data()); auto bp = buffer(impl_, partials); auto state = impl_->reduce_pipeline;
  auto command = [impl_->queue commandBuffer]; auto encoder = [command computeCommandEncoder]; [encoder setComputePipelineState:state]; [encoder setBuffer:bi offset:0 atIndex:0]; [encoder setBuffer:bp offset:0 atIndex:1]; [encoder setBytes:&count length:4 atIndex:2]; [encoder dispatchThreadgroups:MTLSizeMake(groups, 1, 1) threadsPerThreadgroup:MTLSizeMake(256, 1, 1)]; [encoder endEncoding]; wait(command);
  const float* values = static_cast<const float*>(bp.contents); return std::accumulate(values, values + groups, 0.0F);
}
}  // namespace metalweave
#else
namespace metalweave { struct MetalBackend::Impl {}; MetalBackend::MetalBackend(Limits): impl_(new Impl{}) {} MetalBackend::~MetalBackend(){ delete impl_; } bool MetalBackend::available() const { return false; } MetalDeviceInfo MetalBackend::device_info() const { return {}; } Array MetalBackend::add(const Array&, const Array&) const { throw std::runtime_error("Metal backend not compiled"); } Array MetalBackend::matmul_tiled(const Array&, const Array&) const { throw std::runtime_error("Metal backend not compiled"); } float MetalBackend::reduce_sum(const Array&) const { throw std::runtime_error("Metal backend not compiled"); } }
#endif
