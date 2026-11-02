#include <stdint.h>
#include <stdbool.h>
#include <string.h>

extern void meh_retain(int64_t value);

#include "meh_bridge.h"

void cManagedTuplePair(TupleManagedRecord first, int64_t sentinel, TupleManagedRecord second, meh_ret_cManagedTuplePair *out)
{
	out->f0 = first.marker + second.marker;
	out->f1 = first;
	if (out->f1.values != NULL) meh_retain((int64_t)out->f1.values);
	if (out->f1.items != NULL) meh_retain((int64_t)out->f1.items);
	if (out->f1.tags != NULL) meh_retain((int64_t)out->f1.tags);
	out->f2 = sentinel;
	out->f3 = second;
	if (out->f3.values != NULL) meh_retain((int64_t)out->f3.values);
	if (out->f3.items != NULL) meh_retain((int64_t)out->f3.items);
	if (out->f3.tags != NULL) meh_retain((int64_t)out->f3.tags);
	out->f4 = sentinel + 1;
}

void cTuple(int64_t seed, meh_ret_cTuple *out)
{
	out->f0 = seed;
	out->f1.left = seed * 2;
	out->f1.right = seed * 3;
	out->f2 = seed * 4;
	out->f3 = 1.5;
}

void cScalarTuple(int64_t seed, meh_ret_cScalarTuple *out)
{
	out->f0 = seed + 1;
	out->f1 = seed + 2;
}

void cBoolTuple(int64_t seed, meh_ret_cBoolTuple *out)
{
	out->f0.value = true;
	out->f1 = seed != 23;
	out->f2 = seed;
}

void cNestedTuple(int64_t seed, meh_ret_cNestedTuple *out)
{
	out->f0.leaf.value = seed + 1;
	out->f0.tail = seed + 2;
	out->f1 = seed + 3;
}

void cBigNestedTuple(int64_t seed, meh_ret_cBigNestedTuple *out)
{
	out->f0 = seed;
	out->f1.leaf.first = seed + 1;
	out->f1.leaf.second = seed + 2;
	out->f1.leaf.third = seed + 3;
	out->f1.leaf.fourth = seed + 4;
	out->f1.tail = seed + 5;
	out->f2 = seed + 6;
}

void cOwnedTuple(char *text, meh_ret_cOwnedTuple *out)
{
	int64_t size = (int64_t)strlen(text);
	out->f0.left = size * 10;
	out->f0.right = size * 10 + 1;
	out->f1 = size * 10 + 2;
}

void cManagedTuple(meh_ret_cManagedTuple *out)
{
	out->f0.text = meh_str_new("tuple", 5);
	out->f0.code = 34;
	out->f1 = 17;
}

ManagedTupleRecord cManagedSingle(void)
{
	ManagedTupleRecord result;
	result.text = meh_str_new("single", 6);
	result.code = 23;
	return result;
}

int64_t cManagedInspect(ManagedTupleRecord record)
{
	return (int64_t)record.text->length + record.code;
}

void cManagedErrorTuple(meh_ret_cManagedErrorTuple *out)
{
	out->f0.problem = meh_str_new("native error", 12);
	out->f0.code = 27;
	out->f1 = 28;
}

void cManagedNestedTuple(meh_ret_cManagedNestedTuple *out)
{
	out->f0 = 31;
	out->f1.record.text = meh_str_new("nested", 6);
	out->f1.record.code = 32;
	out->f1.tail = 33;
	out->f2 = 34;
}

int64_t cClassInspect(CExternNestedClassRecord value)
{
	return (value.leaf.object != NULL ? 100 : 0) + value.code;
}

int64_t cClassIdentity(CExternClassIdentityRecord value, void *expected, void *wrong)
{
	return value.leaf.object == expected && value.leaf.object != wrong ? 100 + value.leaf.marker + value.code : -1;
}

CExternClassRecord cClassResult(void *value)
{
	CExternClassRecord result = {0};
	if (value != NULL)
	{
		meh_retain((int64_t)value);
		result.object = value;
	}
	result.code = value != NULL ? 1 : 9;
	return result;
}

CExternClassRecord cClassNullResult(void)
{
	CExternClassRecord result = {0};
	result.code = 9;
	return result;
}

void cClassTuple(void *value, meh_ret_cClassTuple *out)
{
	out->f0 = 10;
	if (value != NULL)
	{
		meh_retain((int64_t)value);
		out->f1.leaf.object = value;
	}
	else
	{
		out->f1.leaf.object = NULL;
	}
	out->f1.code = 12;
	out->f2 = 11;
}

int64_t cInterfaceOnly(CExternInterfaceOnly record)
{
	return (record.source.data != NULL ? 1 : 0) + (record.source.itab != NULL ? 2 : 0);
}

int64_t cInterfaceWide(CExternInterfaceWide record)
{
	int64_t flags = (record.source.data != NULL ? 1 : 0) + (record.source.itab != NULL ? 2 : 0);
	return flags * 100 + record.code;
}

int64_t cInterfaceNestedWide(CExternInterfaceNestedWide record)
{
	int64_t flags = (record.leaf.source.data != NULL ? 1 : 0) + (record.leaf.source.itab != NULL ? 2 : 0);
	return flags * 100 + record.code;
}

CExternInterfaceOnly cInterfaceOnlyReturn(CExternInterfaceOnly record)
{
	if (record.source.data != NULL) meh_retain((int64_t)record.source.data);
	return record;
}

CExternInterfaceNestedWide cInterfaceNestedWideReturn(CExternInterfaceNestedWide record)
{
	if (record.leaf.source.data != NULL) meh_retain((int64_t)record.leaf.source.data);
	return record;
}

void cInterfaceTuple(CExternInterfaceOnly record, meh_ret_cInterfaceTuple *out)
{
	if (record.source.data != NULL) meh_retain((int64_t)record.source.data);
	out->f0 = record;
	out->f1 = 77;
}

int64_t cFlatText(CExternFlatTextRecord record)
{
	return record.text->length + record.left + record.right;
}

int64_t cFlatError(CExternFlatErrorRecord record)
{
	return record.problem->length + record.left + record.right;
}

void cSyncTuple(CExternSyncRecord record, meh_ret_cSyncTuple *out)
{
	out->f0 = record.marker + 1;
	out->f1.lock = record.lock;
	out->f1.group = record.group;
	out->f1.marker = record.marker + 2;
}
