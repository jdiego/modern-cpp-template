# Toolchain: Homebrew LLVM (clang + libc++) on macOS
# Usage: cmake --preset macos-llvm-debug   (or -DCMAKE_TOOLCHAIN_FILE=<this file>)

# Locate Homebrew LLVM (override with -DLLVM_PREFIX=... if needed)
if(NOT LLVM_PREFIX)
  execute_process(
    COMMAND brew --prefix llvm
    OUTPUT_VARIABLE LLVM_PREFIX
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET)
endif()
if(NOT LLVM_PREFIX OR NOT EXISTS "${LLVM_PREFIX}/bin/clang++")
  set(LLVM_PREFIX "/opt/homebrew/opt/llvm")
endif()
if(NOT EXISTS "${LLVM_PREFIX}/bin/clang++")
  message(FATAL_ERROR "Homebrew LLVM not found at ${LLVM_PREFIX}. Run: brew install llvm")
endif()

set(CMAKE_C_COMPILER   "${LLVM_PREFIX}/bin/clang")
set(CMAKE_CXX_COMPILER "${LLVM_PREFIX}/bin/clang++")

# Link against Homebrew's libc++/libunwind (not the older system libc++)
set(_llvm_link_flags
    "-L${LLVM_PREFIX}/lib/c++ -L${LLVM_PREFIX}/lib/unwind -lunwind -Wl,-rpath,${LLVM_PREFIX}/lib/c++")

set(CMAKE_EXE_LINKER_FLAGS_INIT    "${_llvm_link_flags}")
set(CMAKE_SHARED_LINKER_FLAGS_INIT "${_llvm_link_flags}")
set(CMAKE_MODULE_LINKER_FLAGS_INIT "${_llvm_link_flags}")
