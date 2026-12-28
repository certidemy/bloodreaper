/* 128-bit integer division builtins, missing from this LLVM toolchain's
   compiler-rt. BloodReaper's engine crypto (prime math) needs __udivti3.
   Shift-subtract long division: uses only shifts, compares and subtraction,
   so clang does NOT lower these back to the 128-bit divide intrinsics.
   Behaviour matches compiler-rt (division by zero is undefined there too). */
typedef unsigned __int128 u128;
typedef __int128 i128;

u128 __udivmodti4(u128 a, u128 b, u128 *rem) {
    u128 q = 0, r = 0;
    for (int i = 127; i >= 0; --i) {
        r = (r << 1) | ((a >> i) & 1u);
        if (r >= b) { r -= b; q |= ((u128)1 << i); }
    }
    if (rem) *rem = r;
    return q;
}
u128 __udivti3(u128 a, u128 b) { return __udivmodti4(a, b, 0); }
u128 __umodti3(u128 a, u128 b) { u128 r; __udivmodti4(a, b, &r); return r; }
i128 __divti3(i128 a, i128 b) {
    int s = 0; u128 ua = (u128)a, ub = (u128)b;
    if (a < 0) { ua = -(u128)a; s ^= 1; }
    if (b < 0) { ub = -(u128)b; s ^= 1; }
    u128 q = __udivti3(ua, ub);
    return s ? -(i128)q : (i128)q;
}
i128 __modti3(i128 a, i128 b) {
    int s = 0; u128 ua = (u128)a, ub = (u128)b;
    if (a < 0) { ua = -(u128)a; s = 1; }
    if (b < 0) { ub = -(u128)b; }
    u128 r = __umodti3(ua, ub);
    return s ? -(i128)r : (i128)r;
}

#ifdef TEST
#include <stdio.h>
/* read "aHi aLo bHi bLo" (unsigned 64-bit hex) per line, print "qHi qLo rHi rLo" */
int main(void) {
    unsigned long long ah, al, bh, bl;
    while (scanf("%llx %llx %llx %llx", &ah, &al, &bh, &bl) == 4) {
        u128 a = ((u128)ah << 64) | al, b = ((u128)bh << 64) | bl;
        u128 r; u128 q = __udivmodti4(a, b, &r);
        printf("%016llx %016llx %016llx %016llx\n",
            (unsigned long long)(q >> 64), (unsigned long long)q,
            (unsigned long long)(r >> 64), (unsigned long long)r);
    }
    return 0;
}
#endif
