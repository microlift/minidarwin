/* Used for -print_statistics. */
#pragma once

#include <stdint.h>
#include <time.h>

#define KERN_SUCCESS 0
#define KERN_FAILURE 5

typedef int kern_return_t;

struct mach_timebase_info {
	uint32_t numer;
	uint32_t denom;
};

static inline uint64_t
mach_absolute_time(void)
{
	struct timespec now;
	clock_gettime(CLOCK_MONOTONIC, &now);
	return (uint64_t)now.tv_sec * 1000000000ull + (uint64_t)now.tv_nsec;
}

/* mach_absolute_time() above counts nanoseconds. */
static inline kern_return_t
mach_timebase_info(struct mach_timebase_info *info)
{
	info->numer = 1;
	info->denom = 1;
	return KERN_SUCCESS;
}
