/*
 * Force-included into ld64: names that Darwin's libc headers give it without
 * its asking for them, and functions whose Linux namesakes differ.
 */
#pragma once

#include "minidarwin-host.h"

#include <arpa/inet.h>
#include <dlfcn.h>
#include <endian.h>
#include <stdarg.h>
#include <stdlib.h>
#include <string.h>
#include <sys/param.h>
#include <sys/stat.h>

#define __unused __attribute__((__unused__))
#define htonll(value) htobe64(value)
#define ntohll(value) be64toh(value)

/* <ar.h>: a name stored after the member header, as in every Mach-O archive. */
#define AR_EFMT1 "#1/"

/* Only asks Darwin's mmap to tolerate a bad code signature. */
#define MAP_RESILIENT_CODESIGN 0

/* libdispatch's priority for the same class outside Darwin. */
#define QOS_CLASS_USER_INITIATED DISPATCH_QUEUE_PRIORITY_HIGH

/* Text for Darwin's crash reports. */
#define CRSetCrashLogMessage(message) ((void)(message))

typedef Dl_info dl_info;

#ifdef __cplusplus
#include <errno.h>
#include <stdio.h>
#include <string>

/* libSystem's, for the parsers' ABORT(). Weak: a debug ld64 has its own. */
extern "C" __attribute__((__noreturn__, __weak__)) void
__assert_rtn(const char *function, const char *file, int line, const char *message)
{
	fprintf(stderr, "ld: %s, function %s, file %s, line %d.\n", message, function, file, line);
	abort();
}

/* BSD's argument order, for the comparator as well. */
typedef int (*md_bsd_comparator)(void *thunk, const void *left, const void *right);

struct md_bsd_sort {
	void *thunk;
	md_bsd_comparator compare;
};

static inline int
md_bsd_compare(const void *left, const void *right, void *context)
{
	const md_bsd_sort *sort = static_cast<const md_bsd_sort *>(context);
	return sort->compare(sort->thunk, left, right);
}

static inline void
qsort_r(void *base, size_t count, size_t width, void *thunk, md_bsd_comparator compare)
{
	md_bsd_sort sort = { thunk, compare };
	::qsort_r(base, count, width, md_bsd_compare, &sort);
}

/* As Darwin's: creates missing parents, and reports an existing path. */
static inline int
mkpath_np(const char *path, mode_t mode)
{
	std::string partial(path);
	for (size_t slash = partial.find('/', 1); slash != std::string::npos;
	     slash = partial.find('/', slash + 1)) {
		if (mkdir(partial.substr(0, slash).c_str(), mode | S_IWUSR | S_IXUSR) != 0 && errno != EEXIST)
			return errno;
	}
	return mkdir(path, mode) == 0 ? 0 : errno;
}
#endif
