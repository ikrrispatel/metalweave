#include <metal_stdlib>
using namespace metal;

kernel void elementwise_add(device const float* a [[buffer(0)]], device const float* b [[buffer(1)]], device float* out [[buffer(2)]], constant uint& count [[buffer(3)]], uint gid [[thread_position_in_grid]]) {
  if (gid < count) out[gid] = a[gid] + b[gid];
}

kernel void matmul_tiled(device const float* a [[buffer(0)]], device const float* b [[buffer(1)]], device float* out [[buffer(2)]], constant uint& m [[buffer(3)]], constant uint& k [[buffer(4)]], constant uint& n [[buffer(5)]], threadgroup float* tileA [[threadgroup(0)]], threadgroup float* tileB [[threadgroup(1)]], uint2 tid [[thread_position_in_threadgroup]], uint2 group [[threadgroup_position_in_grid]]) {
  constexpr uint tile = 16;
  const uint2 gid = group * tile + tid;
  float sum = 0.0f;
  for (uint base = 0; base < k; base += tile) {
    const uint a_col = base + tid.x, b_row = base + tid.y;
    tileA[tid.y * tile + tid.x] = (gid.y < m && a_col < k) ? a[gid.y * k + a_col] : 0.0f;
    tileB[tid.y * tile + tid.x] = (b_row < k && gid.x < n) ? b[b_row * n + gid.x] : 0.0f;
    threadgroup_barrier(mem_flags::mem_threadgroup);
    for (uint p = 0; p < tile; ++p) sum = fma(tileA[tid.y * tile + p], tileB[p * tile + tid.x], sum);
    threadgroup_barrier(mem_flags::mem_threadgroup);
  }
  if (gid.y < m && gid.x < n) out[gid.y * n + gid.x] = sum;
}

kernel void reduce_sum(device const float* input [[buffer(0)]], device float* partial [[buffer(1)]], constant uint& count [[buffer(2)]], uint tid [[thread_index_in_threadgroup]], uint group [[threadgroup_position_in_grid]], uint lane [[thread_position_in_threadgroup]]) {
  threadgroup float scratch[256]; const uint index = group * 256 + tid; scratch[lane] = index < count ? input[index] : 0.0f;
  threadgroup_barrier(mem_flags::mem_threadgroup);
  for (uint stride = 128; stride > 0; stride >>= 1) { if (lane < stride) scratch[lane] += scratch[lane + stride]; threadgroup_barrier(mem_flags::mem_threadgroup); }
  if (lane == 0) partial[group] = scratch[0];
}

kernel void scan_exclusive(device const float* input [[buffer(0)]], device float* output [[buffer(1)]], constant uint& count [[buffer(2)]], uint gid [[thread_position_in_grid]]) {
  if (gid >= count) return; float sum = 0.0f; for (uint i = 0; i < gid; ++i) sum += input[i]; output[gid] = sum;
}
