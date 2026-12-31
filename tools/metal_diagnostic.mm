#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <iostream>

int main() {
  @autoreleasepool {
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    if (device == nil) { std::cout << "device=unavailable\n"; return 2; }
    std::cout << "device=available name=" << device.name.UTF8String << "\n";
    id<MTLCommandQueue> queue = [device newCommandQueue];
    if (queue == nil) { std::cout << "queue=unavailable\n"; return 3; }
    std::cout << "queue=available\n";
    NSString* source = @"kernel void add(device const float* a [[buffer(0)]], device float* b [[buffer(1)]], uint gid [[thread_position_in_grid]]) { b[gid] = a[gid] + 1.0f; }";
    NSError* error = nil;
    id<MTLLibrary> library = [device newLibraryWithSource:source options:nil error:&error];
    if (library == nil) { std::cout << "shader=failed message=" << (error.localizedDescription.UTF8String ?: "unknown") << "\n"; return 4; }
    std::cout << "shader=compiled\n";
    id<MTLFunction> function = [library newFunctionWithName:@"add"];
    id<MTLComputePipelineState> pipeline = [device newComputePipelineStateWithFunction:function error:&error];
    if (pipeline == nil) { std::cout << "pipeline=failed message=" << (error.localizedDescription.UTF8String ?: "unknown") << "\n"; return 5; }
    float input[1] = {41.0f}, output[1] = {0.0f};
    id<MTLBuffer> in_buffer = [device newBufferWithBytes:input length:sizeof(input) options:MTLResourceStorageModeShared];
    id<MTLBuffer> out_buffer = [device newBufferWithBytes:output length:sizeof(output) options:MTLResourceStorageModeShared];
    id<MTLCommandBuffer> command = [queue commandBuffer];
    id<MTLComputeCommandEncoder> encoder = [command computeCommandEncoder];
    [encoder setComputePipelineState:pipeline]; [encoder setBuffer:in_buffer offset:0 atIndex:0]; [encoder setBuffer:out_buffer offset:0 atIndex:1];
    [encoder dispatchThreads:MTLSizeMake(1, 1, 1) threadsPerThreadgroup:MTLSizeMake(1, 1, 1)]; [encoder endEncoding]; [command commit]; [command waitUntilCompleted];
    if (command.status == MTLCommandBufferStatusError) { std::cout << "execution=failed message=" << (command.error.localizedDescription.UTF8String ?: "unknown") << "\n"; return 6; }
    std::cout << "execution=complete output=" << static_cast<float*>(out_buffer.contents)[0] << "\n";
    return static_cast<float*>(out_buffer.contents)[0] == 42.0f ? 0 : 7;
  }
}
