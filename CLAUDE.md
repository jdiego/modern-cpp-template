# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A C++23 project *template*: the `Greeter` library is a placeholder, and the CMake setup, CI and scaffolding are the real product. Requires CMake 3.25+ and GCC 13 / Clang 16 / MSVC 19.38 or newer.

## Commands

```bash
export CPM_SOURCE_CACHE=~/.cache/cpm      # avoids re-downloading dependencies per build dir

cmake --preset dev                        # configure (Debug, tests + standalone) into build/dev
cmake --build --preset dev
ctest --preset dev
```

Presets: `dev`, `release`, `rel-with-debug`, `asan` (ASan + UBSan), `tsan`, `coverage`, `warnings-as-errors`. `rel-with-debug` has no build or test preset, and `tsan` and `warnings-as-errors` have no test preset; use `cmake --build build/<preset>` and `ctest --test-dir build/<preset> --output-on-failure` for those.

**Single test:** CTest sees the whole suite as one test (`ModernCppProjectTestRunner`), so `ctest -R` cannot select a case. Pass the boost-ext/ut test name to the runner:

```bash
./build/dev/bin/ModernCppProjectTestRunner version
./build/dev/bin/ModernCppProjectTestRunner --list-test-names-only
```

**Formatting** (Format.cmake targets, available in any configured build dir):

```bash
cmake --build --preset dev --target check-clang-format   # check C++ only
cmake --build --preset dev --target fix-clang-format     # fix C++ only
```

`format` / `fix-format` / `check-format` also cover CMake files and fail if `cmake-format` is not installed. CI does not check formatting, and several existing files already fail the check.

**Public header self-containment:** `cmake --build --preset dev --target all_verify_interface_header_sets`. This is not part of the default build.

**Makefile:** `make test`, `make docs`, `make install` and `make clean` start with `rm -rf build`, which also deletes every preset's build tree. They configure directly into `build/`.

## Architecture

Three CMake projects share one library:

- **Root** defines the `modern_cpp_project` library and, only when `PROJECT_IS_TOP_LEVEL`, adds `test/` and `standalone/`. Consumers using `add_subdirectory`/CPM get just the library.
- **`test/` and `standalone/`** are also configurable on their own (`cmake -S test -B build/test`). If the library target does not exist yet, they pull in the root through `CPMAddPackage(... SOURCE_DIR ..)`. Changes to them must work in both modes. CI covers both: `standalone.yml` builds `-S standalone`, and `install.yml` installs the library and then builds `-S test` with `-DTEST_USE_INSTALLED_VERSION=ON` against `find_package`.
- **`all/`** is a meta-project that combines `standalone/` and `test/` for IDEs.

Library details that span files:

- **Option names.** Options are declared in `cmake/StandardSettings.cmake` as `${PROJECT_NAME_UPPERCASE}_*`, i.e. `MODERN_CPP_PROJECT_*`. CMake variables are case-sensitive, so a check using `${PROJECT_NAME}_*` or `${MODULE_NAME}_*` does not see them.
- **Headers** are exposed through the `public_headers` `FILE_SET`, not `target_include_directories`. `packageProject(... HEADER_SETS public_headers)` installs them, using the vendored `cmake/PackageProject.cmake`.
- **Two library branches.** The root `CMakeLists.txt` has separate `INTERFACE` (`MODERN_CPP_PROJECT_BUILD_HEADERS_ONLY=ON`) and compiled branches. Changes to target setup usually need to go in both. Header-only mode skips tests and standalone.
- **Version** comes from `project(VERSION ...)` in the root, which generates `modern_cpp_project/version.hpp` in the build dir from `cmake/version.hpp.in`. `packageProject` also generates a second header with the same name from `cmake/version.h.in` (under `PackageProjectInclude/`), with different macros (`_VERSION_MAJOR` instead of `_MAJOR_VERSION`, and no `_NAME`). Both get installed, under `include/modern_cpp_project/` and `include/modern_cpp_project-<version>/modern_cpp_project/` respectively; only `MODERN_CPP_PROJECT_VERSION` is common to both. `test/src/greeter_test.cpp` hard-codes `1.0.0`, so a version bump must update it too.
- **Sources** are globbed with `CONFIGURE_DEPENDS`; new files in `src/`, `include/`, `test/src/` and `standalone/src/` need no CMake edit.
- **Dependencies** go through CPM. Runtime dependencies that consumers need must also be appended to `${PROJECT_NAME}_DEPENDENCIES` so the installed package config finds them.
- **spdlog** is built with `SPDLOG_USE_STD_FORMAT`, so use `std::format`, not `fmt::`.

Tests use boost-ext/ut: suites are global `ut::suite<"Name">` objects that run automatically, which is why `test/src/main.cpp` is just `return 0`.

## Warnings, analyzers and coverage

- `set_project_warnings(<target> <as_errors>)` in `cmake/CompilerWarnings.cmake` is called for the library (top-level builds only), the test runner and the standalone app. Flags are `PRIVATE`, so they do not reach consumers. Warnings are errors only with `MODERN_CPP_PROJECT_WARNINGS_AS_ERRORS=ON`, which the Ubuntu and macOS workflows set; run the `warnings-as-errors` preset before pushing.
- Dependencies are added with `SYSTEM YES` so their headers do not trigger these warnings. Do the same for new ones.
- `MODERN_CPP_PROJECT_ENABLE_CLANG_TIDY` / `_ENABLE_CPPCHECK` analyze the library target only, and configuring fails if the tool is missing. `.clang-tidy` enables almost every check as an error, so a finding breaks the build.
- `MODERN_CPP_PROJECT_ENABLE_CODE_COVERAGE` takes effect only when tests are built; the flags are added in `test/CMakeLists.txt`.
- `extern/` and `cmake/ClangFormat.cmake` are not included by any build.

## Renaming the template

`bash scripts/rename_project.sh MyProject` rewrites `modern_cpp_project`, `MODERN_CPP_PROJECT` and `Greeter`/`greeter` in place, renames the include directory, then builds and tests with the `dev` preset. It edits by plain text replacement across `.md`, `.yml`, `.json`, CMake and C++ files, so run it only on a clean tree, and keep those identifiers spelled consistently when adding files.
