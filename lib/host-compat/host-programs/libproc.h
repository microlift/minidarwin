/*
 * launchd's list of stray processes, which only PID 1 takes. The host build
 * never runs as PID 1, so this reports failure rather than imitate libproc.
 */
#pragma once

#include <errno.h>
#include <stdint.h>
#include <sys/types.h>

#define PROC_PIDT_SHORTBSDINFO 13
#define PROC_PIDT_SHORTBSDINFO_SIZE ((int)sizeof(struct proc_bsdshortinfo))

struct proc_bsdshortinfo {
	uint32_t pbsi_ppid;
	uint32_t pbsi_pgid;
	uint32_t pbsi_status;
	char pbsi_comm[16];
};

static inline int
proc_listallpids(void *buffer, int size)
{
	(void)buffer;
	(void)size;
	errno = ENOSYS;
	return -1;
}

static inline int
proc_pidinfo(int pid, int flavor, uint64_t arg, void *buffer, int size)
{
	(void)pid;
	(void)flavor;
	(void)arg;
	(void)buffer;
	(void)size;
	errno = ENOSYS;
	return -1;
}
