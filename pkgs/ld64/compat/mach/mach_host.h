/*
 * -print_statistics' paging counters. There is no Mach host to ask, so the
 * query fails, which ld64 reports as zeros.
 */
#pragma once

#include <mach/mach_time.h>
#include <unistd.h>

#define HOST_VM_INFO 2
#define vm_page_size ((unsigned long)sysconf(_SC_PAGESIZE))

typedef unsigned int natural_t;
typedef natural_t mach_msg_type_number_t;
typedef natural_t host_t;
typedef int *host_info_t;

typedef struct {
	natural_t active_count;
	natural_t wire_count;
	natural_t faults;
	natural_t pageins;
	natural_t pageouts;
} vm_statistics_data_t;

static inline host_t
mach_host_self(void)
{
	return 0;
}

static inline kern_return_t
host_statistics(host_t host, int flavor, host_info_t info, mach_msg_type_number_t *count)
{
	(void)host;
	(void)flavor;
	(void)info;
	(void)count;
	return KERN_FAILURE;
}
