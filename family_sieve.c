// family_sieve.c - perfect powers among derangement numbers D(n) = A000166(n), structured search.
//
// For a prime exponent k and every d = 3^r * 11^s with 0 <= r, s < k, this program tests every
//     n = d * b^k + 1  with  1 <= b  and  n <= X
// and prints the candidates (k, r, s, b) for which D(n) could be a k-th power.
//
// Facts used (both elementary; the first is proved in Lean in the accompanying file):
//   (1) S(n) := (-1)^n D(n) satisfies S(0) = 1, S(n) = 1 - n*S(n-1), and S(n) mod q depends only on n mod q.
//   (2) If D(n) = a^k, then for every prime q the residue D(n) mod q is 0 or a k-th power residue.
// So a candidate is discarded as soon as one prime q gives a nonzero residue that is not a k-th power.
// Only primes q = 1 (mod k) are used (for other q every residue is a k-th power); for k = 2 these are
// the odd primes.  A candidate that passes all NP primes is printed as SURVIVOR.  A survivor is not
// claimed to be a k-th power; it only was not excluded.  The expected survivors are b = 1 with r = s = 0
// (n = 2, D(2) = 1) for every k, and k = 2, r = 1, s = 0, b = 1 (n = 4, D(4) = 9 = 3^2).
//
// For fixed (k, d, q) the residue of D(n) mod q depends only on b mod 2q (n mod q, and the parity of n,
// which is the parity of b+1 because d is odd).  When the range of b is long, the first NB primes are
// applied to 64 consecutive values of b at once (one machine word), the other primes to the rare survivors.
//
// usage: family_sieve k X [threads]        (X in decimal, X < 2^120)
// build: gcc -O2 -fopenmp -o family_sieve family_sieve.c
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <omp.h>

typedef unsigned __int128 u128;
#define NP 100                       // primes per exponent
#define WORDS (1u << 14)             // 2^20 values of b per block
#define BITSIEVE_MIN (1ull << 22)    // use the word-parallel sieve when the range of b is at least this long

static int is_prime(uint64_t x) {
    if (x < 2) return 0;
    for (uint64_t d = 2; d * d <= x; d++) if (x % d == 0) return 0;
    return 1;
}
static uint64_t powmod(uint64_t b, uint64_t e, uint64_t m) {
    uint64_t r = 1 % m; b %= m;
    while (e) { if (e & 1) r = r * b % m; b = b * b % m; e >>= 1; }   // m < 2^31, so no overflow
    return r;
}
// largest b with d * b^k <= M  (0 if d > M)
static uint64_t kth_root_bound(u128 M, u128 d, int k) {
    if (d > M) return 0;
    u128 Q = M / d;                                   // need b^k <= Q
    uint64_t lo = 1, hi = 1;
    for (;;) {                                        // find hi with hi^k > Q
        u128 p = 1; int over = 0;
        for (int i = 0; i < k; i++) { if (p > Q / hi) { over = 1; break; } p *= hi; }
        if (over) break;
        lo = hi; hi *= 2;
    }
    while (hi - lo > 1) {
        uint64_t mid = lo + (hi - lo) / 2;
        u128 p = 1; int over = 0;
        for (int i = 0; i < k; i++) { if (p > Q / mid) { over = 1; break; } p *= mid; }
        if (over) hi = mid; else lo = mid;
    }
    return lo;
}
static void print_u128(u128 x) {
    char buf[64]; int i = 63; buf[i] = 0;
    if (x == 0) buf[--i] = '0';
    while (x) { buf[--i] = (char)('0' + (int)(x % 10)); x /= 10; }
    fputs(buf + i, stdout);
}

static int      K;                   // the exponent
static uint32_t P[NP];               // the primes q = 1 (mod k)
static uint32_t *S[NP];              // S[i][j] = S(j) mod P[i], 0 <= j < P[i]
static uint8_t  *KTH[NP];            // KTH[i][x] = 1 when x is 0 or a k-th power residue mod P[i]

// 1 when D(d*b^k + 1) mod P[i] is 0 or a k-th power residue
static inline int passes(int i, uint64_t dmodq, uint64_t b) {
    uint32_t q = P[i];
    uint32_t nm = (uint32_t)((dmodq * powmod(b % q, (uint64_t)K, q) + 1) % q);   // n mod q
    uint32_t v = S[i][nm];
    uint32_t D = (b & 1) ? v : (q - v) % q;          // b odd -> n even -> D(n) = S(n); else D(n) = -S(n)
    return KTH[i][D];
}

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: %s k X [threads]\n", argv[0]); return 2; }
    K = atoi(argv[1]);
    if (K < 2 || !is_prime((uint64_t)K)) { fprintf(stderr, "k must be prime\n"); return 2; }
    u128 X = 0; for (char *c = argv[2]; *c; c++) { if (*c < '0' || *c > '9') { fprintf(stderr, "bad X\n"); return 2; } X = X * 10 + (u128)(*c - '0'); }
    int threads = argc > 3 ? atoi(argv[3]) : 4;
    int NB = (K == 2) ? 26 : 16;     // primes applied word-parallel
    omp_set_num_threads(threads);

    int np = 0;
    for (uint64_t q = 3; np < NP; q += 2) if (q % (uint64_t)K == 1 && is_prime(q)) {
        uint32_t *s = malloc(sizeof(uint32_t) * q);
        s[0] = 1 % q;
        for (uint64_t j = 1; j < q; j++) s[j] = (uint32_t)(((q - j) * s[j - 1] + 1) % q);   // S(j) = 1 - j*S(j-1)
        uint8_t *kth = calloc(q, 1);
        for (uint64_t x = 0; x < q; x++) kth[powmod(x, (uint64_t)K, q)] = 1;
        P[np] = (uint32_t)q; S[np] = s; KTH[np] = kth; np++;
    }
    printf("exponent k=%d  X=", K); print_u128(X);
    printf("  primes %u..%u (%d primes, the first %d word-parallel)\n", P[0], P[NP - 1], NP, NB);

    u128 M = X - 1;                                   // need d * b^k <= X - 1
    u128 total_candidates = 0; uint64_t total_passed = 0, total_survivors = 0;
    u128 d3 = 1;
    for (int r = 0; r < K && d3 <= M; r++, d3 *= 3) {
        u128 d = d3;
        for (int s = 0; s < K && d <= M; s++, d *= 11) {
            uint64_t B = kth_root_bound(M, d, K);
            if (B == 0) continue;
            uint64_t dm[NP]; for (int i = 0; i < NP; i++) dm[i] = (uint64_t)(d % P[i]);
            uint64_t passed = 0, survivors = 0;
            if (B < BITSIEVE_MIN) {
                #pragma omp parallel for schedule(dynamic, 4096) reduction(+:passed, survivors)
                for (uint64_t b = 1; b <= B; b++) {
                    int i = 0;
                    for (; i < NP; i++) { if (!passes(i, dm[i], b)) break; if (i == NB - 1) passed++; }
                    if (i == NP) { survivors++;
                        #pragma omp critical
                        printf("SURVIVOR k=%d r=%d s=%d b=%llu\n", K, r, s, (unsigned long long)b); }
                }
            } else {
                // word patterns: pat[i][j] holds, in bit t, the verdict for b = j + t (mod 2q)
                uint64_t **pat = malloc(sizeof(uint64_t *) * NB);
                for (int i = 0; i < NB; i++) {
                    uint32_t q = P[i], m2 = 2 * q;
                    uint8_t *ok = malloc(m2);
                    for (uint32_t j = 0; j < m2; j++) ok[j] = (uint8_t)passes(i, dm[i], j);
                    pat[i] = malloc(sizeof(uint64_t) * m2);
                    for (uint32_t j = 0; j < m2; j++) {
                        uint64_t w = 0;
                        for (int t = 0; t < 64; t++) if (ok[(j + (uint32_t)t) % m2]) w |= 1ull << t;
                        pat[i][j] = w;
                    }
                    free(ok);
                }
                uint64_t nblocks = B / (64ull * WORDS) + 1;
                #pragma omp parallel reduction(+:passed, survivors)
                {
                    uint64_t *blk = malloc(sizeof(uint64_t) * WORDS);
                    #pragma omp for schedule(dynamic, 16)
                    for (uint64_t blkno = 0; blkno < nblocks; blkno++) {
                        uint64_t b0 = blkno * 64ull * WORDS;
                        memset(blk, 0xff, sizeof(uint64_t) * WORDS);
                        for (int i = 0; i < NB; i++) {
                            uint32_t m2 = 2 * P[i], step = 64 % m2, j = (uint32_t)(b0 % m2);
                            const uint64_t *pt = pat[i];
                            for (uint32_t w = 0; w < WORDS; w++) { blk[w] &= pt[j]; j += step; if (j >= m2) j -= m2; }
                        }
                        for (uint32_t w = 0; w < WORDS; w++) {
                            uint64_t bits = blk[w];
                            while (bits) {
                                int t = __builtin_ctzll(bits); bits &= bits - 1;
                                uint64_t b = b0 + 64ull * w + (uint64_t)t;
                                if (b < 1 || b > B) continue;
                                passed++;
                                int i = NB;
                                for (; i < NP; i++) if (!passes(i, dm[i], b)) break;
                                if (i == NP) { survivors++;
                                    #pragma omp critical
                                    printf("SURVIVOR k=%d r=%d s=%d b=%llu\n", K, r, s, (unsigned long long)b); }
                            }
                        }
                    }
                    free(blk);
                }
                for (int i = 0; i < NB; i++) free(pat[i]);
                free(pat);
            }
            printf("family k=%d r=%d s=%d  b<=%llu  passed_first_%d=%llu  survivors=%llu\n",
                   K, r, s, (unsigned long long)B, NB, (unsigned long long)passed, (unsigned long long)survivors);
            fflush(stdout);
            total_candidates += B; total_passed += passed; total_survivors += survivors;
        }
    }
    printf("done k=%d X=", K); print_u128(X);
    printf(" candidates="); print_u128(total_candidates);
    printf(" passed_first_%d=%llu survivors=%llu\n", NB, (unsigned long long)total_passed, (unsigned long long)total_survivors);
    return 0;
}
