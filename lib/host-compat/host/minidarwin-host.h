/*
 * Force-included into Apple's build-time tools when the build machine is not
 * Darwin (lib/host-compat.nix). libbsd's overlay supplies the BSD half of
 * <sys/cdefs.h>; these are Apple's additions to it, with the meaning they have
 * for a compiler without Clang's attributes.
 */
#pragma once

#include <stdint.h>
#include <sys/types.h>
#include <sys/cdefs.h>

/* XNU's headers name the architecture as Apple's compiler does. */
#if defined(__aarch64__) && !defined(__arm64__)
#define __arm64__ 1
#endif

#define __private_extern__ __attribute__((__visibility__("hidden")))

#define __enum_decl(name, type, ...) typedef type name; enum __VA_ARGS__
#define __options_decl(name, type, ...) typedef type name; enum __VA_ARGS__
#define __enum_closed_decl(name, type, ...) typedef type name; enum __VA_ARGS__
#define __options_closed_decl(name, type, ...) typedef type name; enum __VA_ARGS__
#define __kernel_ptr_semantics

/* Availability annotations, for a deployment target that is not Apple's. */
#define __OSX_AVAILABLE(version)
#define __IOS_AVAILABLE(version)
#define __TVOS_AVAILABLE(version)
#define __WATCHOS_AVAILABLE(version)
#define __WATCHOS_PROHIBITED
#define __TVOS_PROHIBITED
