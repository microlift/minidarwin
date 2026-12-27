/*
 * Every architecture the tools are given is little-endian, as is the build
 * machine (arch.h), so nothing is ever swapped.
 */
#pragma once

#include <stdio.h>
#include <stdlib.h>
#include <mach/mach_init.h>
#include <mach-o/arch.h>
#include <mach-o/fat.h>
#include <mach-o/loader.h>
#include <mach-o/nlist.h>

static inline void
md_unexpected_swap(void)
{
	fprintf(stderr, "kextsymboltool: byte swapping is not supported on this host\n");
	abort();
}

#define swap_mach_header(header, order) md_unexpected_swap()
#define swap_mach_header_64(header, order) md_unexpected_swap()
#define swap_segment_command(command, order) md_unexpected_swap()
#define swap_segment_command_64(command, order) md_unexpected_swap()
#define swap_symtab_command(command, order) md_unexpected_swap()
#define swap_uuid_command(command, order) md_unexpected_swap()
#define swap_nlist(symbols, count, order) md_unexpected_swap()
#define swap_nlist_64(symbols, count, order) md_unexpected_swap()
