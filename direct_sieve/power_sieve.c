// Residue sieve for perfect powers among derangement numbers D(n) = A000166(n).
//
// Fact used (Lean: signedMod_period in DerangementPowers.lean): for every modulus p,
//     (-1)^n D(n)  is periodic in n with period p   (mod p).
// So D(n) mod p depends only on n mod 2p.  If D(n) = a^k then D(n) mod p is a k-th power residue
// (possibly 0) for every prime p.  For each prime exponent k we take primes p = 1 (mod k) and remove
// every n whose residue is not a k-th power.  Whatever survives all primes is printed.
//
// usage: power_sieve N [threads] [kmax] [dump]
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <omp.h>

#define MAXP 96          // sieve primes per exponent
#define MAXK 16          // prime exponents handled

typedef struct { int k, np; uint32_t mod[MAXP]; uint8_t *ok[MAXP]; } Exp;

static int is_prime(uint32_t x) {
    if (x < 2) return 0;
    for (uint32_t d = 2; (uint64_t)d * d <= x; d++) if (x % d == 0) return 0;
    return 1;
}
static uint64_t powmod(uint64_t b, uint64_t e, uint64_t m) {
    uint64_t r = 1 % m; b %= m;
    while (e) { if (e & 1) r = r * b % m; b = b * b % m; e >>= 1; }
    return r;
}
// ok[j] for j = n mod 2p: 1 when D(n) mod p is a k-th power residue or zero.
static uint8_t *table(uint32_t p, int k) {
    uint8_t *kth = calloc(p, 1);
    for (uint32_t x = 0; x < p; x++) kth[powmod(x, k, p)] = 1;
    uint32_t *s = malloc(sizeof(uint32_t) * p);   // s[r] = (-1)^r D(r) mod p, r < p
    s[0] = 1 % p;
    for (uint32_t r = 1; r < p; r++)               // s(r) = -r s(r-1) + 1
        s[r] = (uint32_t)(((uint64_t)(p - r % p) * s[r - 1] + 1) % p);
    uint8_t *ok = malloc(2 * p);
    for (uint32_t j = 0; j < 2 * p; j++) {
        uint32_t v = s[j % p];
        uint32_t d = (j & 1) ? (p - v) % p : v;    // D(n) = (-1)^n s(n)
        ok[j] = kth[d];
    }
    free(kth); free(s);
    return ok;
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "usage: %s N [threads] [kmax] [dump]\n", argv[0]); return 2; }
    uint64_t N = strtoull(argv[1], 0, 10);
    int threads = argc > 2 ? atoi(argv[2]) : 4;
    int kmax = argc > 3 ? atoi(argv[3]) : 0;
    int dump = argc > 4;
    Exp exps[MAXK]; int ne = 0;
    for (int k = 2; ne < MAXK; k++) {
        if (!is_prime(k)) continue;
        if (kmax ? k > kmax : ((k < 63 ? (1ULL << k) : ~0ULL) > N)) break;   // need only 2^k <= N
        Exp *e = &exps[ne++]; e->k = k; e->np = 0;
        for (uint32_t p = 3; e->np < MAXP; p += 2)
            if (p % k == 1 % k && is_prime(p)) { e->mod[e->np] = 2 * p; e->ok[e->np] = table(p, k); e->np++; }
    }
    fprintf(stderr, "N=%llu exponents:", (unsigned long long)N);
    for (int i = 0; i < ne; i++) fprintf(stderr, " %d(p<=%u)", exps[i].k, exps[i].mod[exps[i].np - 1] / 2);
    fprintf(stderr, "\n");
    uint64_t survivors = 0, checks = 0;
    omp_set_num_threads(threads);
    const uint64_t CH = 1ULL << 24;
    uint64_t nchunks = N / CH + 1;
    #pragma omp parallel for schedule(dynamic, 1) reduction(+:survivors, checks)
    for (uint64_t c = 0; c < nchunks; c++) {
        uint64_t lo = c * CH, hi = lo + CH - 1 < N ? lo + CH - 1 : N;
        uint32_t first[MAXK];                       // n mod (first modulus) kept incrementally
        for (int i = 0; i < ne; i++) first[i] = (uint32_t)(lo % exps[i].mod[0]);
        for (uint64_t n = lo; n <= hi; n++) {
            for (int i = 0; i < ne; i++) {
                const Exp *e = &exps[i];
                uint32_t j0 = first[i];
                if (++first[i] == e->mod[0]) first[i] = 0;
                if (!e->ok[0][j0]) { if (dump) { printf("K %llu %d %u\n", (unsigned long long)n, e->k, e->mod[0] / 2); } continue; }
                int t = 1;
                for (; t < e->np; t++) if (!e->ok[t][n % e->mod[t]]) break;
                checks += t;
                if (t == e->np) {
                    survivors++;
                    #pragma omp critical
                    printf("SURVIVOR n=%llu k=%d\n", (unsigned long long)n, e->k);
                } else if (dump) printf("K %llu %d %u\n", (unsigned long long)n, e->k, e->mod[t] / 2);
            }
        }
    }
    printf("done N=%llu exponents=%d survivors=%llu extra_checks=%llu\n",
           (unsigned long long)N, ne, (unsigned long long)survivors, (unsigned long long)checks);
    return 0;
}
