#pragma once

#include <errno.h>
#include <stdint.h>
#include <unistd.h>

/* As dyld's: -1 if the path does not fit. */
static inline int
_NSGetExecutablePath(char *path, uint32_t *size)
{
	ssize_t length = readlink("/proc/self/exe", path, *size);
	if (length < 0 || (uint32_t)length >= *size)
		return -1;
	path[length] = '\0';
	return 0;
}
