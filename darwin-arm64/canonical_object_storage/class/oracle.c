#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include "meh_bridge.h"

struct SlotProbeShadow {
	uint32_t refcount;
	uint32_t header_pad;
	int64_t s8;
	int64_t s16;
	int64_t s32;
	uint64_t u8;
	uint64_t u16;
	uint64_t u32;
	uint8_t first;
	uint8_t second;
	uint8_t bool_pad[6];
	int64_t sentinel;
	uint64_t reserved[16];
	void *managed;
	uint64_t tail[16];
};

_Static_assert(offsetof(struct SlotProbeShadow, refcount) == 0, "header offset");
_Static_assert(offsetof(struct SlotProbeShadow, s8) == 8, "s8 slot offset");
_Static_assert(offsetof(struct SlotProbeShadow, s16) == 16, "s16 slot offset");
_Static_assert(offsetof(struct SlotProbeShadow, s32) == 24, "s32 slot offset");
_Static_assert(offsetof(struct SlotProbeShadow, u8) == 32, "u8 slot offset");
_Static_assert(offsetof(struct SlotProbeShadow, u16) == 40, "u16 slot offset");
_Static_assert(offsetof(struct SlotProbeShadow, u32) == 48, "u32 slot offset");
_Static_assert(offsetof(struct SlotProbeShadow, first) == 56, "first bool offset");
_Static_assert(offsetof(struct SlotProbeShadow, second) == 57, "second bool offset");
_Static_assert(offsetof(struct SlotProbeShadow, sentinel) == 64, "sentinel offset");
_Static_assert(offsetof(struct SlotProbeShadow, managed) == 200, "managed pointer offset");
_Static_assert(sizeof(struct SlotProbeShadow) == 336, "shadow size");

static void poison64(void *slot) { memset(slot, 0xa5, sizeof(uint64_t)); }

int64_t poisonClassSlots(void *raw)
{
	struct SlotProbeShadow *value = raw;
	poison64(&value->s8);
	poison64(&value->s16);
	poison64(&value->s32);
	poison64(&value->u8);
	poison64(&value->u16);
	poison64(&value->u32);
	value->first = 0xa5;
	value->second = 0x5a;
	poison64(&value->sentinel);
	return 0;
}

int64_t checkClassSlots(void *raw, meh_list *expected)
{
	const struct SlotProbeShadow *value = raw;
	int64_t failures = 0;
	if (value->s8 != -1) failures |= 1;
	if (value->s16 != INT16_MIN) failures |= 2;
	if (value->s32 != INT32_MIN) failures |= 4;
	if (value->u8 != UINT64_C(0x80)) failures |= 8;
	if (value->u16 != UINT64_C(0x8000)) failures |= 16;
	if (value->u32 != UINT64_C(0x80000000)) failures |= 32;
	if (value->first != 1 || value->second != 0) failures |= 64;
	if (value->sentinel != INT64_C(0x1122334455667788)) failures |= 128;
	if (value->managed != (void *)expected) failures |= 256;
	return failures;
}
