/*
 * Force-included into the host builds of this project's own programs, over
 * what Apple's build tools need (../host): lib/host-compat.nix.
 */
#pragma once

#include "minidarwin-host.h"

/* struct stat's times, whose POSIX names Darwin does not use. */
#define st_atimespec st_atim
#define st_mtimespec st_mtim
