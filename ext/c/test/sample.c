/* ring.c: a fixed ring of samples
 * with a block comment over lines */
#include <stdint.h>
#include <stdio.h>
#include "ring.h"

#define RING_CAP 64u
#define MAX(a, b) ((a) > (b) ? (a) : (b))
#define LOG(fmt, ...) fprintf(stderr, fmt __VA_OPT__(,) __VA_ARGS__)
#if defined(__GNUC__) && !defined(RING_NO_INLINE)
#  define RING_INLINE static inline
#elif __has_include(<stdalign.h>)
#warning no inline here, the ring's push will be a call
#else
#error this compiler isn't one we know
#endif

typedef struct ring {
    uint32_t head, tail;
    double   data[RING_CAP]; // newest at head
} ring_t;

enum mode { MODE_OFF = 0, MODE_ON = 0x1F, MODE_MASK = 0b1010'1010 };

static const char *names[] = { "off", "on \"hot\"", u8"caf\xc3\xa9", L"wide" };
static const wchar_t wide = L'\x3b1';
static const char16_t *utf16 = u"sixteen", bom = u'\xFEFF';
static const char32_t *utf32 = U"thirty-two", face = U'\U0001F600', dash = u8'-';
constexpr size_t big = 1'000'000;
_Static_assert(sizeof(uint64_t) == 8, "u64 is 8 bytes");

[[nodiscard]] static bool ring_push(ring_t *r, double v)
{
    if (r == NULL || r->head - r->tail >= RING_CAP) return false;
    r->data[r->head++ % RING_CAP] = v;
    return true;
}

/* the registers of a timer, named as its datasheet names them */
struct timer { volatile uint32_t CTRL, COUNT; };
union word { uint32_t u; float f; };

static uint32_t timer_restart(struct timer *t, union word seed)
{
    uint32_t was = t->COUNT;
    t->CTRL |= MODE_ON;
    t->COUNT = seed.u;
    return was;
}

static int classify(int c)
{
    switch (c) {
    case 'a': case '\n': case '\'': case '\\': return 1;
    case '\x7f': case '\0': return 2;
    default: goto out;
    }
out:
    return c == '"' ? 3 : 0;
}

int main(int argc, char **argv)
{
    ring_t r = { .head = 0, .tail = 0 };
    float f = 1.5e-3f + 0x1p-3 + 2.0f;
    unsigned long long n = 0xFFFFFFFFull + 077 + 42UL;
    FILE *out = argc > 1 ? fopen(argv[1], "w") : stdout;
    for (size_t i = 0; i < MAX(big, RING_CAP); i++) {
        if (!ring_push(&r, (double)i * f)) break;
    }
    fprintf(out, "%s:%d %s: %u of %llu\n", __FILE__, __LINE__, names[MODE_ON != 0], r.head, n);
    /* closed */ fclose(out);
    return 0;
}
