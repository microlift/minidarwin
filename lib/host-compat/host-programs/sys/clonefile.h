/* APFS clones: not supported, which callers take as a reason to copy. */
#pragma once

#include <errno.h>
#include <stdint.h>

#define CLONE_NOFOLLOW 0x0001
#define CLONE_NOOWNERCOPY 0x0002

static inline int
clonefile(const char *from, const char *to, uint32_t flags)
{
	(void)from;
	(void)to;
	(void)flags;
	errno = ENOTSUP;
	return -1;
}
