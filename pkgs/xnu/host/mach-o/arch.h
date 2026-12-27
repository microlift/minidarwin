/* kextsymboltool's use of <mach-o/arch.h>: the build machine's byte order. */
#pragma once

#include <mach/machine.h>

enum NXByteOrder { NX_UnknownByteOrder, NX_LittleEndian, NX_BigEndian };

typedef struct {
	const char *name;
	cpu_type_t cputype;
	cpu_subtype_t cpusubtype;
	enum NXByteOrder byteorder;
	const char *description;
} NXArchInfo;

static inline const NXArchInfo *
NXGetLocalArchInfo(void)
{
#if __BYTE_ORDER__ != __ORDER_LITTLE_ENDIAN__
#error "XNU's tools are only supported on little-endian build machines"
#endif
	static const NXArchInfo local = { .name = "host", .byteorder = NX_LittleEndian };
	return &local;
}
