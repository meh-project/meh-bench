#include <stddef.h>
#include <stdint.h>
#include <string.h>

struct NarrowRecordShadow {
	int64_t s8;
	int64_t s16;
	uint64_t u32;
	uint8_t flag;
	uint8_t flag_pad[7];
	int64_t sentinel;
	uint64_t reserved[16];
};
struct RecordBoxShadow {
	uint32_t refcount;
	uint32_t header_pad;
	struct NarrowRecordShadow *value;
};

_Static_assert(offsetof(struct NarrowRecordShadow, s8) == 0, "record s8 offset");
_Static_assert(offsetof(struct NarrowRecordShadow, s16) == 8, "record s16 offset");
_Static_assert(offsetof(struct NarrowRecordShadow, u32) == 16, "record u32 offset");
_Static_assert(offsetof(struct NarrowRecordShadow, flag) == 24, "record bool offset");
_Static_assert(offsetof(struct NarrowRecordShadow, sentinel) == 32, "record sentinel offset");
_Static_assert(sizeof(struct NarrowRecordShadow) == 168, "record size");
_Static_assert(offsetof(struct RecordBoxShadow, value) == 8, "box record pointer offset");

static void poison64(void *slot) { memset(slot, 0xa5, sizeof(uint64_t)); }

int64_t poisonRecord(void *raw)
{
	struct RecordBoxShadow *box = raw;
	if (box->value == NULL) return 1;
	poison64(&box->value->s8);
	poison64(&box->value->s16);
	poison64(&box->value->u32);
	box->value->flag = 0xa5;
	poison64(&box->value->sentinel);
	return 0;
}

int64_t checkRecord(void *raw)
{
	const struct RecordBoxShadow *box = raw;
	if (box->value == NULL) return 1;
	const struct NarrowRecordShadow *value = box->value;
	int64_t failures = 0;
	if (value->s8 != -1) failures |= 1;
	if (value->s16 != INT16_MIN) failures |= 2;
	if (value->u32 != UINT64_C(0x80000000)) failures |= 4;
	if (value->flag != 1) failures |= 8;
	if (value->sentinel != INT64_C(0x1122334455667788)) failures |= 16;
	return failures;
}

struct NarrowRecordShadow makeNarrowRecord(void)
{
	struct NarrowRecordShadow result = {0};
	result.s8 = -1;
	result.s16 = INT16_MIN;
	result.u32 = UINT64_C(0x80000000);
	result.flag = 1;
	result.sentinel = INT64_C(0x1122334455667788);
	return result;
}
