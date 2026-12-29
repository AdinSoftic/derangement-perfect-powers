/* table_check.c: second computation for the table up to N (README section 2).
 *
 * For every prime p <= N the residue F(p) mod p of F(p) = 1! + 2! + ... + (p-1)! is computed
 * by direct summation, and the primes with residue 0 are printed.  The Lean file proves that
 * for N = 2^20 these are 3 and 11; this program does not use Lean.
 *
 * Build: gcc -O2 -fopenmp -o table_check table_check.c
 * Run:   ./table_check 1048576
 * Limits: N < 2^31 (residues and products stay below 2^62).  Time grows like N^2 / log N:
 * about a minute for N = 2^20 on 6 threads.
 */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>

int main(int argc, char **argv) {
    if (argc != 2) { fprintf(stderr, "usage: %s N\n", argv[0]); return 2; }
    uint64_t N = strtoull(argv[1], NULL, 10);
    if (N < 2 || N >= ((uint64_t)1 << 31)) { fprintf(stderr, "N out of range\n"); return 2; }
    unsigned char *composite = calloc(N + 1, 1);
    if (!composite) { fprintf(stderr, "no memory\n"); return 2; }
    for (uint64_t i = 2; i * i <= N; i++)
        if (!composite[i])
            for (uint64_t j = i * i; j <= N; j += i) composite[j] = 1;
    uint64_t nprimes = 0, nzero = 0;
    #pragma omp parallel for schedule(dynamic, 256) reduction(+:nprimes, nzero)
    for (uint64_t p = 2; p <= N; p++) {
        if (composite[p]) continue;
        uint64_t fact = 1, sum = 0;              /* fact = i! mod p, sum = 1! + ... + i! mod p */
        for (uint64_t i = 1; i < p; i++) {
            fact = fact * i % p;
            sum += fact;
            if (sum >= p) sum -= p;
        }
        nprimes++;
        if (sum == 0) {
            nzero++;
            #pragma omp critical
            printf("p = %llu divides 1! + ... + (p-1)!\n", (unsigned long long)p);
        }
    }
    printf("N = %llu: %llu primes tested, %llu with residue 0\n",
           (unsigned long long)N, (unsigned long long)nprimes, (unsigned long long)nzero);
    free(composite);
    return 0;
}
