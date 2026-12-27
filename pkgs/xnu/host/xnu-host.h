/*
 * Force-included into XNU's build-time tools (SETUP/) when the build machine
 * is not Darwin, over ../../../lib/host-compat/host: names of Darwin's libc.
 */
#pragma once

#include "minidarwin-host.h"

#define __unused __attribute__((__unused__))
