cmake_minimum_required(VERSION 3.16)
project(askl-clang-indexer LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# System dependencies
#
# CONFIG first, module mode as the fallback, because the two build environments
# need different ones:
#
#   * nix provides protobuf 36.2, whose abseil dependency must be on the link
#     line -- only the CONFIG package protobuf ships declares it, and
#     CMake's bundled FindProtobuf builds a protobuf::libprotobuf with no
#     interface dependencies, so linking fails on
#     libabsl_log_internal_check_op.so.
#
#   * debian:trixie (docker/Dockerfile) packages a protobuf old enough not to
#     need abseil, and ships NO protobuf-config.cmake at all -- requiring
#     CONFIG there fails configure outright, which silently stopped every
#     indexer image from rebuilding.
find_package(Protobuf QUIET CONFIG)
if(NOT Protobuf_FOUND)
    find_package(Protobuf REQUIRED)
endif()
find_package(Threads REQUIRED)

# Find libclang
# Accept LIBCLANG_PATH / LIBCLANG_INCLUDE_PATH as cmake vars or env vars
find_library(LIBCLANG_LIB clang
  HINTS ${LIBCLANG_PATH} ENV LIBCLANG_PATH
  PATHS /usr/lib /usr/lib/llvm-21/lib
)
find_path(LIBCLANG_INCLUDE_DIRS clang-c/Index.h
  HINTS ${LIBCLANG_INCLUDE_PATH} ENV LIBCLANG_INCLUDE_PATH
  PATHS /usr/include /usr/lib/llvm-21/include
)
if(NOT LIBCLANG_LIB)
  message(FATAL_ERROR "Could not find libclang. Set LIBCLANG_PATH env var.")
endif()
if(NOT LIBCLANG_INCLUDE_DIRS)
  message(FATAL_ERROR "Could not find clang-c/Index.h. Set LIBCLANG_INCLUDE_PATH env var.")
endif()
message(STATUS "Found libclang: ${LIBCLANG_LIB}")
message(STATUS "Found clang headers: ${LIBCLANG_INCLUDE_DIRS}")

# Fetched dependencies are pinned by full commit hash, never by tag: a tag is
# a name the upstream owner can move, a hash is not. The tag each hash was
# read from is kept beside it; to upgrade, take the new tag's hash from
# `git ls-remote --tags <repository>` (the peeled `^{}` line if the tag is
# annotated) and change both.

# Header-only CLI library
include(FetchContent)
FetchContent_Declare(
  CLI11
  GIT_REPOSITORY https://github.com/CLIUtils/CLI11.git
  GIT_TAG 37bb6edc5317e99af72ef48405e65d9ca5218861 # v2.6.2
)
FetchContent_MakeAvailable(CLI11)

# Google Test
FetchContent_Declare(
  googletest
  GIT_REPOSITORY https://github.com/google/googletest.git
  GIT_TAG f8d7d77c06936315286eb55f8de22cd23c188571 # v1.14.0
)
FetchContent_MakeAvailable(googletest)

# Generate protobuf C++ files
set(PROTO_SRC_DIR ${CMAKE_CURRENT_SOURCE_DIR}/proto)
set(PROTO_OUT_DIR ${CMAKE_CURRENT_BINARY_DIR}/proto)
file(MAKE_DIRECTORY ${PROTO_OUT_DIR})

set(PROTO_SRCS ${PROTO_OUT_DIR}/index.pb.cc)
set(PROTO_HDRS ${PROTO_OUT_DIR}/index.pb.h)

add_custom_command(
  OUTPUT ${PROTO_SRCS} ${PROTO_HDRS}
  COMMAND protobuf::protoc
    --cpp_out=${CMAKE_CURRENT_BINARY_DIR}
    -I${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}/proto/index.proto
  DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/proto/index.proto
  COMMENT "Generating protobuf C++ files"
)

# Static library with all source files except main.cpp
add_library(askl-clang-indexer-lib STATIC
  src/compilation_db.cpp
  src/expr_use.cpp
  src/indexer.cpp
  src/macro_paste.cpp
  src/stage1.cpp
  src/stage2.cpp
  src/symbol_table.cpp
  src/proto_builder.cpp
  ${PROTO_SRCS}
)

target_include_directories(askl-clang-indexer-lib PUBLIC
  ${CMAKE_CURRENT_SOURCE_DIR}/src
  ${CMAKE_CURRENT_BINARY_DIR}
  ${LIBCLANG_INCLUDE_DIRS}
)

target_link_libraries(askl-clang-indexer-lib PUBLIC
  ${LIBCLANG_LIB}
  protobuf::libprotobuf
  Threads::Threads
)

# Main executable
add_executable(askl-clang-indexer src/main.cpp)

target_link_libraries(askl-clang-indexer PRIVATE
  askl-clang-indexer-lib
  CLI11::CLI11
)

# Test executable
enable_testing()

add_executable(askl-clang-indexer-test test/indexer_test.cpp)

target_compile_definitions(askl-clang-indexer-test PRIVATE
  FIXTURE_DIR="${CMAKE_CURRENT_SOURCE_DIR}/test"
)

target_link_libraries(askl-clang-indexer-test PRIVATE
  askl-clang-indexer-lib
  GTest::gtest_main
)

include(GoogleTest)
gtest_discover_tests(askl-clang-indexer-test)
