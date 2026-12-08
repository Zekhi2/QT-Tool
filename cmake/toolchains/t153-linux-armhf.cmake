# Allwinner T153 (Quad Cortex-A7 ARMv7-A hard-float) CMake cross-compilation toolchain
#
# Required environment or CMake cache variables:
#   T153_SYSROOT          Path to target rootfs/sysroot
#   QT_HOST_PATH          Path to host Qt 6 installation (for moc/rcc/qmlcachegen)
#
# Optional variables:
#   T153_TOOLCHAIN_PREFIX Cross compiler prefix (default: arm-linux-gnueabihf-)
#   T153_QT_TARGET_PREFIX Path to target Qt 6 prefix inside or alongside sysroot (appended to CMAKE_PREFIX_PATH)

set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR arm)

if(NOT DEFINED T153_TOOLCHAIN_PREFIX OR "${T153_TOOLCHAIN_PREFIX}" STREQUAL "")
    if(DEFINED ENV{T153_TOOLCHAIN_PREFIX} AND NOT "$ENV{T153_TOOLCHAIN_PREFIX}" STREQUAL "")
        set(T153_TOOLCHAIN_PREFIX "$ENV{T153_TOOLCHAIN_PREFIX}" CACHE STRING "Cross toolchain prefix")
    else()
        set(T153_TOOLCHAIN_PREFIX "arm-linux-gnueabihf-" CACHE STRING "Cross toolchain prefix")
    endif()
endif()

if(NOT DEFINED T153_SYSROOT OR "${T153_SYSROOT}" STREQUAL "")
    if(DEFINED ENV{T153_SYSROOT} AND NOT "$ENV{T153_SYSROOT}" STREQUAL "")
        set(T153_SYSROOT "$ENV{T153_SYSROOT}" CACHE PATH "Target ARMv7 sysroot")
    else()
        message(FATAL_ERROR "T153_SYSROOT must be set to the Allwinner T153 target sysroot directory")
    endif()
endif()

if(NOT DEFINED QT_HOST_PATH OR "${QT_HOST_PATH}" STREQUAL "")
    if(DEFINED ENV{QT_HOST_PATH} AND NOT "$ENV{QT_HOST_PATH}" STREQUAL "")
        set(QT_HOST_PATH "$ENV{QT_HOST_PATH}" CACHE PATH "Host Qt 6 installation for codegen tools")
    else()
        message(FATAL_ERROR "QT_HOST_PATH must be set to the host Qt 6 directory for moc/rcc/qmlcachegen")
    endif()
endif()

set(CMAKE_SYSROOT "${T153_SYSROOT}")
set(CMAKE_C_COMPILER "${T153_TOOLCHAIN_PREFIX}gcc")
set(CMAKE_CXX_COMPILER "${T153_TOOLCHAIN_PREFIX}g++")
set(CMAKE_AR "${T153_TOOLCHAIN_PREFIX}ar" CACHE FILEPATH "Archiver")
set(CMAKE_RANLIB "${T153_TOOLCHAIN_PREFIX}ranlib" CACHE FILEPATH "Ranlib")

set(_t153_arch_flags "-march=armv7-a -mtune=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard")
set(CMAKE_C_FLAGS_INIT "${_t153_arch_flags}")
set(CMAKE_CXX_FLAGS_INIT "${_t153_arch_flags}")

list(APPEND CMAKE_FIND_ROOT_PATH "${T153_SYSROOT}")
if(DEFINED T153_QT_TARGET_PREFIX AND NOT "${T153_QT_TARGET_PREFIX}" STREQUAL "")
    list(APPEND CMAKE_FIND_ROOT_PATH "${T153_QT_TARGET_PREFIX}")
    list(APPEND CMAKE_PREFIX_PATH "${T153_QT_TARGET_PREFIX}")
elseif(DEFINED ENV{T153_QT_TARGET_PREFIX} AND NOT "$ENV{T153_QT_TARGET_PREFIX}" STREQUAL "")
    list(APPEND CMAKE_FIND_ROOT_PATH "$ENV{T153_QT_TARGET_PREFIX}")
    list(APPEND CMAKE_PREFIX_PATH "$ENV{T153_QT_TARGET_PREFIX}")
endif()

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

option(EDGE_TARGET_EMBEDDED "Default EdgeConsole to embedded 1024x600 touch profile" ON)
