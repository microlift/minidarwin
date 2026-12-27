/*
 * The number of CPUs, for the parser's threads. ld64 also asks for the kernel
 * release, to guess an SDK version from the running system when none is given;
 * that fails here, so nothing is guessed.
 */
#pragma once

#include <errno.h>
#include <string.h>
#include <unistd.h>

#define CTL_KERN 1
#define CTL_HW 6
#define KERN_OSRELEASE 2
#define HW_NCPU 3

static inline int
sysctl(int *name, unsigned int count, void *old, size_t *oldSize, void *newValue, size_t newSize)
{
	(void)newSize;
	if (count != 2 || name[0] != CTL_HW || name[1] != HW_NCPU || newValue != NULL ||
	    *oldSize != sizeof(int)) {
		errno = ENOTSUP;
		return -1;
	}
	int cpus = (int)sysconf(_SC_NPROCESSORS_ONLN);
	memcpy(old, &cpus, sizeof(cpus));
	return 0;
}
