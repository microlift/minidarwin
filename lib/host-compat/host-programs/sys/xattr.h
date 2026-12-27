/* listxattr(2) with Darwin's options argument. */
#pragma once

#include <errno.h>
#include_next <sys/xattr.h>

#define XATTR_NOFOLLOW 0x0001

static inline ssize_t
md_listxattr(const char *path, char *names, size_t size, int options)
{
	if (options & ~XATTR_NOFOLLOW) {
		errno = EINVAL;
		return -1;
	}
	return options & XATTR_NOFOLLOW ? llistxattr(path, names, size)
	                                : listxattr(path, names, size);
}

#define listxattr(path, names, size, options) md_listxattr(path, names, size, options)
