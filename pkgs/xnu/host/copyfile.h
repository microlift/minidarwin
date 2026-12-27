/* fcopyfile(3) for installfile: file contents only. */
#pragma once

#include <errno.h>
#include <stddef.h>
#include <stdint.h>
#include <unistd.h>

typedef uint32_t copyfile_flags_t;
#define COPYFILE_DATA (1 << 3)

static inline int
fcopyfile(int from, int to, void *state, copyfile_flags_t flags)
{
	char buffer[65536];
	ssize_t count;

	if (state != NULL || flags != COPYFILE_DATA) {
		errno = ENOTSUP;
		return -1;
	}
	while ((count = read(from, buffer, sizeof(buffer))) > 0) {
		for (ssize_t done = 0, n; done < count; done += n) {
			if ((n = write(to, buffer + done, (size_t)(count - done))) < 0)
				return -1;
		}
	}
	return count < 0 ? -1 : 0;
}
