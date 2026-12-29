#!/usr/bin/env python3
"""Independent check of family_sieve.c (perfect powers among derangement numbers, A000166).

Three checks, all with Python integers and code written separately from the C program:

  exact   D(n) is computed exactly for n <= NMAX.  For each prime q used by the C program the residue
          obtained from "S(n) mod q depends only on n mod q" is compared with the exact D(n) mod q,
          and the exact perfect powers D(n) = a^k (a > 1, k > 1) are listed (expected: only n = 4).
  lemma   For n <= NMAX and every prime p dividing n-1 that does not divide 1! + ... + (p-1)!,
          the exact p-adic valuations of D(n) and of n-1 are compared (expected: equal).
  recount For small X the candidates n = 3^r 11^s b^k + 1 <= X are enumerated again and tested with
          Euler's criterion; the counts and survivors must equal the output of the C program.
          With a fifth argument PROCS the enumeration is split over that many processes.

usage: python3 family_check.py exact NMAX
       python3 family_check.py lemma NMAX
       python3 family_check.py recount K X PATH_TO_family_sieve [PROCS]
"""
import multiprocessing
import subprocess
import sys

NP = 100


def is_prime(x):
    if x < 2:
        return False
    d = 2
    while d * d <= x:
        if x % d == 0:
            return False
        d += 1
    return True


def primes_for(k):
    out, q = [], 3
    while len(out) < NP:
        if q % k == 1 and is_prime(q):
            out.append(q)
        q += 2
    return out


def signed_table(q):
    """S(j) mod q for 0 <= j < q, with S(0) = 1 and S(j) = 1 - j*S(j-1)."""
    s = [1 % q]
    for j in range(1, q):
        s.append((1 - j * s[-1]) % q)
    return s


def residue(n, q, table):
    """D(n) mod q from the periodicity of S."""
    v = table[n % q]
    return v if n % 2 == 0 else (-v) % q


def is_kth_or_zero(x, k, q):
    """Euler's criterion for q = 1 (mod k)."""
    return x % q == 0 or pow(x, (q - 1) // k, q) == 1


def iroot(m, k):
    """floor of the k-th root of m (Newton's iteration from above)."""
    if m < 2:
        return m
    x = 1 << ((m.bit_length() + k - 1) // k)
    while True:
        y = ((k - 1) * x + m // x ** (k - 1)) // k
        if y >= x:
            return x
        x = y


def exact(nmax):
    D = [1, 0]
    for n in range(2, nmax + 1):
        D.append((n - 1) * (D[n - 1] + D[n - 2]))
    bad = 0
    for k in (2, 3, 5, 7, 11, 13, 89):
        for q in primes_for(k):
            t = signed_table(q)
            for n in range(nmax + 1):
                if residue(n, q, t) != D[n] % q:
                    bad += 1
    print(f"exact: residues from periodicity against exact D(n) mod q, n <= {nmax}: {bad} mismatches")
    powers = []
    for n in range(nmax + 1):
        if D[n] < 2:
            continue
        for k in range(2, D[n].bit_length() + 1):
            if not is_prime(k):
                continue
            a = iroot(D[n], k)
            if a > 1 and a ** k == D[n]:
                powers.append((n, k, a))
    print(f"exact: perfect powers D(n) = a^k with a > 1, n <= {nmax}: {powers}")
    return bad == 0 and powers == [(4, 2, 3)]


def lemma(nmax):
    D = [1, 0]
    for n in range(2, nmax + 1):
        D.append((n - 1) * (D[n - 1] + D[n - 2]))

    def val(p, x):
        v = 0
        while x % p == 0:
            x //= p
            v += 1
        return v

    exceptional = {}
    checked = bad = 0
    for n in range(3, nmax + 1):
        m, p = n - 1, 2
        while p * p <= m:
            if m % p == 0:
                while m % p == 0:
                    m //= p
                for pp in (p,):
                    if pp not in exceptional:
                        f, tot = 1, 0
                        for i in range(1, pp):
                            f = f * i % pp
                            tot = (tot + f) % pp
                        exceptional[pp] = (tot == 0)
                    if not exceptional[pp]:
                        checked += 1
                        if val(pp, D[n]) != val(pp, n - 1):
                            bad += 1
            p += 1
        if m > 1:
            pp = m
            if pp not in exceptional:
                f, tot = 1, 0
                for i in range(1, pp):
                    f = f * i % pp
                    tot = (tot + f) % pp
                exceptional[pp] = (tot == 0)
            if not exceptional[pp]:
                checked += 1
                if val(pp, D[n]) != val(pp, n - 1):
                    bad += 1
    exc = sorted(p for p, e in exceptional.items() if e)
    print(f"lemma: primes p <= {nmax} dividing 1! + ... + (p-1)!: {exc}")
    print(f"lemma: pairs (n, p) checked for v_p(D(n)) = v_p(n-1), n <= {nmax}: {checked}, failures: {bad}")
    return bad == 0 and exc == [3, 11]


_W = {}  # per-process tables for the split enumeration


def _init(k):
    _W["k"] = k
    _W["qs"] = primes_for(k)
    _W["tables"] = [signed_table(q) for q in _W["qs"]]


def _chunk(job):
    """Candidates b in [lo, hi] of the family d: (number passing the first NB primes, survivors)."""
    d, lo, hi, NB = job
    k, qs, tables = _W["k"], _W["qs"], _W["tables"]
    passed, surv = 0, []
    for b in range(lo, hi + 1):
        n = d * b ** k + 1
        i = 0
        while i < NP and is_kth_or_zero(residue(n, qs[i], tables[i]), k, qs[i]):
            i += 1
        if i >= NB:
            passed += 1
        if i == NP:
            surv.append(b)
    return d, passed, surv


def recount(k, X, binary, procs=1):
    NB = 26 if k == 2 else 16
    families = []
    M = X - 1
    d3, r = 1, 0
    while r < k and d3 <= M:
        d, s = d3, 0
        while s < k and d <= M:
            families.append((r, s, d, iroot(M // d, k)))
            d *= 11
            s += 1
        d3 *= 3
        r += 1
    step = 1000000
    jobs = [(d, lo, min(lo + step - 1, B), NB) for (_, _, d, B) in families for lo in range(1, B + 1, step)]
    if procs > 1:
        with multiprocessing.Pool(procs, initializer=_init, initargs=(k,)) as pool:
            results = pool.map(_chunk, jobs, chunksize=1)
    else:
        _init(k)
        results = [_chunk(j) for j in jobs]
    tally = {d: [0, []] for (_, _, d, _) in families}
    for d, passed, surv in results:
        tally[d][0] += passed
        tally[d][1].extend(surv)
    mine = {}
    survivors = []
    for (r, s, d, B) in families:
        mine[(r, s)] = (B, tally[d][0], len(tally[d][1]))
        survivors.extend((k, r, s, b) for b in tally[d][1])
    out = subprocess.run([binary, str(k), str(X), "2"], capture_output=True, text=True, check=True).stdout
    theirs, their_surv = {}, []
    for line in out.splitlines():
        w = line.replace("=", " ").split()
        if line.startswith("family"):
            theirs[(int(w[4]), int(w[6]))] = (int(w[8]), int(w[10]), int(w[12]))
        elif line.startswith("SURVIVOR"):
            their_surv.append((int(w[2]), int(w[4]), int(w[6]), int(w[8])))
    same = mine == theirs and sorted(survivors) == sorted(their_surv)
    total = sum(v[0] for v in mine.values())
    print(f"recount k={k} X={X}: {len(mine)} families, {total} candidates, "
          f"passed first {NB}: {sum(v[1] for v in mine.values())}, survivors {sorted(survivors)}: "
          f"{'equal to' if same else 'DIFFERENT FROM'} the C program")
    return same


if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "exact":
        ok = exact(int(sys.argv[2]))
    elif mode == "lemma":
        ok = lemma(int(sys.argv[2]))
    elif mode == "recount":
        ok = recount(int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], int(sys.argv[5]) if len(sys.argv) > 5 else 1)
    else:
        sys.exit(__doc__)
    sys.exit(0 if ok else 1)
