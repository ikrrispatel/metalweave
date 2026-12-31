# Threat model and resource safety

MetalWeave accepts only in-process, caller-owned FP32 arrays. The main risks
are malformed dimensions, multiplication overflow, invalid dispatch sizes,
out-of-bounds shader indexing, buffer lifetime mistakes, and unbounded memory
requests.

The array constructor checks shape multiplication and data length. CPU
operations enforce a configurable element cap. Metal dispatches use validated
shapes and explicit bounds checks in kernels. Command buffers are synchronously
completed before shared buffer contents are read, which is conservative but
keeps the first release from exposing a use-after-submit contract.

This is not a sandbox: Metal shaders are trusted build artifacts, and host
sanitizers cannot prove GPU memory safety. Future work must add Metal API
validation and a dedicated GPU boundary corpus before relaxing synchronization.
