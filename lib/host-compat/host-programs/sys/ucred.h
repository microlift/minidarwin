/* LOCAL_PEERCRED, over Linux's SO_PEERCRED and SO_PEERGROUPS. */
#pragma once

#include <errno.h>
#include <sys/param.h>
#include <sys/socket.h>
#include <sys/types.h>

#define SOL_LOCAL 0
#define LOCAL_PEERCRED 0x001
#define XUCRED_VERSION 0
#define XUCRED_NGROUPS 16

struct xucred {
	unsigned int cr_version;
	uid_t cr_uid;
	short cr_ngroups;
	gid_t cr_groups[XUCRED_NGROUPS];
};

static inline int
md_local_peercred(int socket, struct xucred *credentials, socklen_t *size)
{
	struct ucred peer;
	gid_t groups[NGROUPS];
	socklen_t peer_size = sizeof(peer), groups_size = sizeof(groups);

	if (*size < sizeof(*credentials)) {
		errno = EINVAL;
		return -1;
	}
	if (getsockopt(socket, SOL_SOCKET, SO_PEERCRED, &peer, &peer_size) < 0 ||
	    getsockopt(socket, SOL_SOCKET, SO_PEERGROUPS, groups, &groups_size) < 0)
		return -1;
	credentials->cr_version = XUCRED_VERSION;
	credentials->cr_uid = peer.uid;
	/* The effective group comes first, as in Darwin's credential. */
	credentials->cr_groups[0] = peer.gid;
	credentials->cr_ngroups = 1;
	for (size_t i = 0; i < groups_size / sizeof(gid_t); i++) {
		if (groups[i] == peer.gid)
			continue;
		if (credentials->cr_ngroups == XUCRED_NGROUPS)
			break;
		credentials->cr_groups[credentials->cr_ngroups++] = groups[i];
	}
	*size = sizeof(*credentials);
	return 0;
}

#define getsockopt(socket, level, option, value, size) \
	((level) == SOL_LOCAL && (option) == LOCAL_PEERCRED \
	    ? md_local_peercred(socket, (struct xucred *)(void *)(value), size) \
	    : (getsockopt)(socket, level, option, value, size))
