/* The <libkern/OSByteOrder.h> operations ld64 uses. */
#pragma once

#include <endian.h>
#include <stdint.h>
#include <string.h>

#define OSSwapInt16(value) __builtin_bswap16(value)
#define OSSwapInt32(value) __builtin_bswap32(value)
#define OSSwapInt64(value) __builtin_bswap64(value)
#define OSSwapBigToHostInt16(value) be16toh(value)
#define OSSwapBigToHostInt32(value) be32toh(value)
#define OSSwapBigToHostInt64(value) be64toh(value)
#define OSSwapHostToBigInt16(value) htobe16(value)
#define OSSwapHostToBigInt32(value) htobe32(value)
#define OSSwapHostToBigInt64(value) htobe64(value)

/* Unaligned accesses at a byte offset from base. */
#define MD_BYTE_ORDER_ACCESS(order, bits, from, to) \
	static inline uint##bits##_t \
	OSRead##order##Int##bits(const volatile void *base, uintptr_t offset) \
	{ \
		uint##bits##_t raw; \
		memcpy(&raw, (const char *)base + offset, sizeof(raw)); \
		return from(raw); \
	} \
	static inline void \
	OSWrite##order##Int##bits(volatile void *base, uintptr_t offset, uint##bits##_t value) \
	{ \
		uint##bits##_t raw = to(value); \
		memcpy((char *)base + offset, &raw, sizeof(raw)); \
	}

MD_BYTE_ORDER_ACCESS(Big, 16, be16toh, htobe16)
MD_BYTE_ORDER_ACCESS(Big, 32, be32toh, htobe32)
MD_BYTE_ORDER_ACCESS(Big, 64, be64toh, htobe64)
MD_BYTE_ORDER_ACCESS(Little, 16, le16toh, htole16)
MD_BYTE_ORDER_ACCESS(Little, 32, le32toh, htole32)
MD_BYTE_ORDER_ACCESS(Little, 64, le64toh, htole64)

#undef MD_BYTE_ORDER_ACCESS
