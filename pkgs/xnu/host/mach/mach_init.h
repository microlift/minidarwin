#pragma once

#include <stdint.h>

#include <libkern/OSByteOrder.h>
#include <mach/machine.h>
#include <mach/vm_prot.h>

typedef int boolean_t;
#define FALSE 0
#define TRUE 1
typedef uintptr_t vm_offset_t;
typedef uintptr_t vm_size_t;

/* The page of the x86_64 target. Darwin's macro has the build machine's. */
#define mach_vm_round_page(size) (((uint64_t)(size) + 0xfff) & ~(uint64_t)0xfff)
