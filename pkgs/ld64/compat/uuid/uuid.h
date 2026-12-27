/* util-linux's libuuid, with Darwin's string type. */
#pragma once

#include_next <uuid/uuid.h>

#ifndef UUID_STR_LEN
#define UUID_STR_LEN 37
#endif

typedef char uuid_string_t[UUID_STR_LEN];
