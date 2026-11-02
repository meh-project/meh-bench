#include "meh_bridge.h"

NestedSmall cNestedSmall(NestedSmall value)
{
	value.leaf.first += 100;
	value.leaf.second += 200;
	value.tail += 300;
	return value;
}

int64_t cNestedSmallRead(NestedSmall value)
{
	return value.leaf.first * 10000 + value.leaf.second * 100 + value.tail;
}

NestedSixteen cNestedSixteen(NestedSixteen value)
{
	value.leaf.value += 100;
	value.tail += 200;
	return value;
}

int64_t cNestedSixteenRead(NestedSixteen value)
{
	return value.leaf.value * 1000 + value.tail;
}

NestedLarge cNestedLarge(NestedLarge value)
{
	value.leaf.first += 100;
	value.leaf.second += 200;
	value.middle += 300;
	value.tail += 400;
	return value;
}

int64_t cNestedLargeRead(NestedLarge value)
{
	return value.leaf.first * 1000 + value.leaf.second * 100 + value.middle * 10 + value.tail;
}

NestedFloat cNestedFloat(NestedFloat value)
{
	value.leaf.first += 1.0;
	value.leaf.second += 2.0;
	value.tail += 3.0;
	return value;
}

double cNestedFloatSum(NestedFloat value)
{
	return value.leaf.first + value.leaf.second + value.tail;
}

NestedSeventeenBools cNestedBoolRecord(NestedSeventeenBools value)
{
	value.leaf.i = !value.leaf.i;
	value.q = !value.q;
	return value;
}

Deep10 cNestedDeep(Deep10 value)
{
	value.child.child.child.child.child.child.child.child.child.child.value += 1;
	return value;
}
