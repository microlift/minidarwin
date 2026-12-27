/* sysctlbyname(3) for a host without Darwin's names: every lookup fails. */
#pragma once

#include <errno.h>
#include <stddef.h>

static inline int
sysctlbyname(const char *name, void *old, size_t *old_size, void *new_value, size_t new_size)
{
	(void)name;
	(void)old;
	(void)old_size;
	(void)new_value;
	(void)new_size;
	errno = ENOENT;
	return -1;
}
