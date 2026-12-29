// Bit sieve for the squares among D(n) in the family n = 3 v^2 + 1, for large ranges.  The mathematics:
//   n = 3 v^2 + 1,  v = 6 t + s with s in {1, 5};  for each prime p >= 5 the value 3 C(n) mod p must be a square or 0,
//   where C(n) = D(n-1) + D(n-2) = s(n-2) - s(n-1) (mod p) depends only on v mod p.
// The first NB primes are applied 64 candidates at a time; the remaining primes are applied to the rare survivors.
// usage: k3_bitsieve V [threads] [count]      ("count" prints how many candidates pass the first NB primes)
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <omp.h>
#define NP 120
#define NB 26
#define WORDS (1u << 14)                 // 2^20 values of t per block
static int is_prime(uint32_t x){ if(x<2)return 0; for(uint32_t d=2;(uint64_t)d*d<=x;d++) if(x%d==0) return 0; return 1; }
static uint32_t P[NP]; static uint8_t *ok[NP];
static uint64_t *pat[2][NB];             // pat[stream][i][r]: bits b = 0..63 for t = r + b (mod p)
int main(int argc, char **argv){
    if (argc < 2) { fprintf(stderr, "usage: %s V [threads] [count]\n", argv[0]); return 2; }
    unsigned __int128 Vbig = 0; for (char *c = argv[1]; *c; c++) Vbig = Vbig * 10 + (*c - '0');
    uint64_t V = (uint64_t)Vbig;
    int threads = argc > 2 ? atoi(argv[2]) : 4, count = argc > 3;
    int np = 0;
    for (uint32_t p = 5; np < NP; p += 2) if (is_prime(p)) {
        uint32_t *s = malloc(4 * p); s[0] = 1;
        for (uint32_t r = 1; r < p; r++) s[r] = (uint32_t)(((uint64_t)(p - r) * s[r-1] + 1) % p);
        uint8_t *sq = calloc(p, 1); for (uint32_t x = 0; x < p; x++) sq[(uint64_t)x * x % p] = 1;
        uint8_t *t = malloc(p);
        for (uint32_t v = 0; v < p; v++) {
            uint32_t n = (uint32_t)((3ULL * v * v + 1) % p);
            uint32_t c = (s[(n + p - 2) % p] + p - s[(n + p - 1) % p]) % p;
            t[v] = sq[3ULL * c % p];
        }
        P[np] = p; ok[np] = t; np++; free(s); free(sq);
    }
    static const int S[2] = {1, 5};
    for (int st = 0; st < 2; st++) for (int i = 0; i < NB; i++) {
        uint32_t p = P[i]; pat[st][i] = malloc(8 * p);
        for (uint32_t r = 0; r < p; r++) {
            uint64_t w = 0;
            for (int b = 0; b < 64; b++) if (ok[i][(6ULL * ((r + b) % p) + S[st]) % p]) w |= 1ULL << b;
            pat[st][i][r] = w;
        }
    }
    fprintf(stderr, "V=%llu bit primes 5..%u, then up to %u\n", (unsigned long long)V, P[NB-1], P[NP-1]);
    uint64_t T = V / 6 + 1;                                   // t ranges over 0..T
    uint64_t nblocks = T / (64ULL * WORDS) + 1;
    uint64_t survivors = 0, passed = 0;
    omp_set_num_threads(threads);
    #pragma omp parallel reduction(+:survivors, passed)
    {
        uint64_t *blk = malloc(8 * WORDS);
        #pragma omp for schedule(dynamic, 16)
        for (uint64_t b = 0; b < nblocks; b++) {
            uint64_t t0 = b * 64ULL * WORDS;
            for (int st = 0; st < 2; st++) {
                memset(blk, 0xff, 8 * WORDS);
                for (int i = 0; i < NB; i++) {
                    uint32_t p = P[i], step = 64 % p, r = (uint32_t)(t0 % p);
                    const uint64_t *pt = pat[st][i];
                    for (uint32_t k = 0; k < WORDS; k++) { blk[k] &= pt[r]; r += step; if (r >= p) r -= p; }
                }
                for (uint32_t k = 0; k < WORDS; k++) {
                    uint64_t w = blk[k];
                    while (w) {
                        int bit = __builtin_ctzll(w); w &= w - 1;
                        uint64_t t = t0 + 64ULL * k + bit;
                        uint64_t v = 6 * t + S[st];
                        if (v > V) continue;
                        passed++;
                        int i = NB;
                        for (; i < np; i++) if (!ok[i][v % P[i]]) break;
                        if (i == np) { survivors++;
                            #pragma omp critical
                            printf("SURVIVOR v=%llu\n", (unsigned long long)v); }
                    }
                }
            }
        }
        free(blk);
    }
    if (count) printf("passed_first_%d_primes=%llu\n", NB, (unsigned long long)passed);
    printf("done V=%llu survivors=%llu\n", (unsigned long long)V, (unsigned long long)survivors);
    return 0;
}
