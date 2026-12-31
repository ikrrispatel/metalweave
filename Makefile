CXX ?= clang++
CXXFLAGS ?= -std=c++20 -O2 -Wall -Wextra -Wpedantic -Wconversion -Wshadow -Iinclude
LDFLAGS ?=
BUILD := build
CPU_SRC := src/cpu_backend.cpp
CLI_SRC := tools/metalweave.cpp

.PHONY: all test test-cpu run benchmark clean

all: $(BUILD)/metalweave-cpu

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/metalweave-cpu: $(CPU_SRC) $(CLI_SRC) include/metalweave/engine.hpp | $(BUILD)
	$(CXX) $(CXXFLAGS) $(CPU_SRC) $(CLI_SRC) -o $@ $(LDFLAGS)

$(BUILD)/metalweave-metal: $(CPU_SRC) src/metal_backend.mm $(CLI_SRC) kernels/metalweave.metal include/metalweave/engine.hpp | $(BUILD)
	$(CXX) $(CXXFLAGS) -fobjc-arc -DMETALWEAVE_METAL=1 $(CPU_SRC) src/metal_backend.mm $(CLI_SRC) -framework Foundation -framework Metal -o $@

test-cpu: $(BUILD)/metalweave-cpu
	$(BUILD)/metalweave-cpu --test

test: test-cpu
	@if [ "$$(uname -s)" = "Darwin" ]; then $(MAKE) $(BUILD)/metalweave-metal && $(BUILD)/metalweave-metal --test; else echo 'Metal integration skipped on non-macOS'; fi

run: $(BUILD)/metalweave-cpu
	$(BUILD)/metalweave-cpu --demo

benchmark: $(BUILD)/metalweave-cpu
	mkdir -p reports
	$(BUILD)/metalweave-cpu --benchmark > reports/benchmark.json

clean:
	rm -rf $(BUILD)
