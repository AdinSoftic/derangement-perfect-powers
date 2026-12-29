#!/usr/bin/env python3
"""Independent check of k3_bitsieve.c (squares among D(3 v^2 + 1), v = +-1 mod 6).

  exact   For v <= VMAX, D(n) and C(n) = D(n-1) + D(n-2) are computed exactly for n = 3 v^2 + 1.
          It is checked that D(n) = 3 v^2 C(n), that the residue of C(n) which the C program uses
          (from the period of S) equals C(n) mod p for the first 120 primes p >= 5, and that
          D(n) is a square only for v = 1 (integer square root).
  recount For v <= V the candidates are enumerated again and tested with Euler's criterion; the
          number passing the first 26 primes and the survivors must equal the output of the C program.

usage: python3 square_check.py exact VMAX
       python3 square_check.py recount V PATH_TO_k3_bitsieve
"""
import subprocess
import sys
from math import isqrt

NP, NB = 120, 26


def is_prime(x):
    if x < 2:
        return False
    d = 2
    while d * d <= x:
        if x % d == 0:
            return False
        d += 1
    return True


def primes():
    out, p = [], 5
    while len(out) < NP:
        if is_prime(p):
            out.append(p)
        p += 2
    return out


def signed_table(p):
    s = [1 % p]
    for j in range(1, p):
        s.append((1 - j * s[-1]) % p)
    return s


def cofactor_residue(n, p, table):
    """C(n) mod p for even n: S(n-2) - S(n-1)."""
    return (table[(n - 2) % p] - table[(n - 1) % p]) % p


def passes(v, p, table):
    c = 3 * cofactor_residue(3 * v * v + 1, p, table) % p
    return c == 0 or pow(c, (p - 1) // 2, p) == 1


def exact(vmax):
    nmax = 3 * vmax * vmax + 1
    D = [1, 0]
    for n in range(2, nmax + 1):
        D.append((n - 1) * (D[n - 1] + D[n - 2]))
    ps = primes()
    tables = [signed_table(p) for p in ps]
    bad, squares = 0, []
    for v in range(1, vmax + 1):
        if v % 6 not in (1, 5):
            continue
        n = 3 * v * v + 1
        C = D[n - 1] + D[n - 2]
        if D[n] != 3 * v * v * C:
            bad += 1
        for p, t in zip(ps, tables):
            if cofactor_residue(n, p, t) != C % p:
                bad += 1
        if isqrt(D[n]) ** 2 == D[n]:
            squares.append(v)
    print(f"exact: v <= {vmax} (n <= {nmax}): {bad} mismatches, D(3 v^2 + 1) is a square for v in {squares}")
    return bad == 0 and squares == [1]


def recount(V, binary):
    ps = primes()
    tables = [signed_table(p) for p in ps]
    passed, survivors = 0, []
    for v in range(1, V + 1):
        if v % 6 not in (1, 5):
            continue
        i = 0
        while i < NP and passes(v, ps[i], tables[i]):
            i += 1
        if i >= NB:
            passed += 1
        if i == NP:
            survivors.append(v)
    out = subprocess.run([binary, str(V), "2", "count"], capture_output=True, text=True, check=True).stdout
    their_passed, their_surv = None, []
    for line in out.splitlines():
        if line.startswith("SURVIVOR"):
            their_surv.append(int(line.split("=")[1]))
        elif line.startswith("passed_first_"):
            their_passed = int(line.split("=")[1])
    same = passed == their_passed and survivors == sorted(their_surv)
    print(f"recount V={V}: passed first {NB}: {passed}, survivors {survivors}: "
          f"{'equal to' if same else 'DIFFERENT FROM'} the C program")
    return same


if __name__ == "__main__":
    if sys.argv[1] == "exact":
        ok = exact(int(sys.argv[2]))
    elif sys.argv[1] == "recount":
        ok = recount(int(sys.argv[2]), sys.argv[3])
    else:
        sys.exit(__doc__)
    sys.exit(0 if ok else 1)
