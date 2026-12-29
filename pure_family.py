#!/usr/bin/env python3
"""Perfect powers among derangement numbers D(n) = A000166(n): the indices n = 3^r * 11^s + 1.

For these n the search over b in family_sieve.c does not bound the exponent, so every prime exponent k
is treated here.  If D(n) = a^k and r >= 1, then k divides v_3(D(n)), because 3 divides n - 1 and n - 1
divides D(n); in the same way k divides v_11(D(n)) if s >= 1.  The two valuations are computed exactly,
which leaves finitely many prime exponents k, and each of them is excluded by a prime q = 1 (mod k)
modulo which D(n) is neither 0 nor a k-th power residue.

Exact valuation: S(n) = (-1)^n D(n) = sum_{i >= 0} (-1)^i n(n-1)...(n-i+1).  The i-th term is divisible
by i!, so modulo p^E only the terms with i < p*E matter.

usage: python3 pure_family.py X          (all n = 3^r 11^s + 1 <= X, n >= 4)
       python3 pure_family.py selftest   (valuations against exact D(n) for n <= 3000)
"""
import sys

E = 600  # valuations are computed modulo p^E; the program stops if a valuation reaches E


def is_prime(x):
    if x < 2:
        return False
    d = 2
    while d * d <= x:
        if x % d == 0:
            return False
        d += 1
    return True


def valuation_of_D(n, p):
    """Exact p-adic valuation of D(n), for n >= 2."""
    mod = p ** E
    total, term = 0, 1
    for i in range(0, min(n, p * E) + 1):
        total = (total + (term if i % 2 == 0 else -term)) % mod
        term = term * (n - i) % mod
    if total == 0:
        raise SystemExit(f"valuation of D({n}) at {p} is at least {E}: raise E")
    v = 0
    while total % p == 0:
        total //= p
        v += 1
    return v


def residue_of_D(n, q):
    """D(n) mod q, from S(j) = 1 - j*S(j-1) and the period q of S modulo q."""
    s = 1 % q
    for j in range(1, n % q + 1):
        s = (1 - j * s) % q
    return s if n % 2 == 0 else (-s) % q


def witness(n, k):
    """A prime q = 1 (mod k) with D(n) mod q nonzero and not a k-th power residue, or None."""
    q, tried = 2 * k + 1 if k > 2 else 3, 0
    while tried < 400:
        if q % k == 1 and is_prime(q):
            tried += 1
            x = residue_of_D(n, q)
            if x != 0 and pow(x, (q - 1) // k, q) != 1:
                return q
        q += 2 if k == 2 else k
    return None


def prime_divisors(g):
    out, p = [], 2
    while p * p <= g:
        if g % p == 0:
            out.append(p)
            while g % p == 0:
                g //= p
        p += 1
    if g > 1:
        out.append(g)
    return out


def run(X):
    from math import gcd
    count = 0
    survivors = []
    r, m3 = 0, 1
    while m3 + 1 <= X:
        s, m = 0, m3
        while m + 1 <= X:
            if m > 1:
                n = m + 1
                count += 1
                vals = []
                if r >= 1:
                    vals.append(valuation_of_D(n, 3))
                if s >= 1:
                    vals.append(valuation_of_D(n, 11))
                g = 0
                for v in vals:
                    g = gcd(g, v)
                notes = []
                for k in prime_divisors(g):
                    q = witness(n, k)
                    if q is None:
                        survivors.append((r, s, k))
                        notes.append(f"k={k}: NOT EXCLUDED")
                    else:
                        notes.append(f"k={k}: excluded by q={q}")
                v3 = vals[0] if r >= 1 else "-"
                v11 = vals[-1] if s >= 1 else "-"
                print(f"r={r} s={s} v3={v3} v11={v11} gcd={g}  " + ("; ".join(notes) if notes else "no prime exponent possible"))
            m *= 11
            s += 1
        m3 *= 3
        r += 1
    print(f"done X={X}: {count} indices n = 3^r 11^s + 1 with 4 <= n <= X, not excluded: {survivors}")
    return survivors


def selftest():
    D = [1, 0]
    for n in range(2, 3001):
        D.append((n - 1) * (D[n - 1] + D[n - 2]))
    bad = checked = 0
    for n in range(2, 3001):
        for p in (3, 11):
            x, v = D[n], 0
            while x % p == 0:
                x //= p
                v += 1
            checked += 1
            if valuation_of_D(n, p) != v:
                bad += 1
        for q in (3, 5, 7, 11, 13, 101, 547, 1279):
            if residue_of_D(n, q) != D[n] % q:
                bad += 1
    print(f"selftest: {checked} valuations and the residues modulo 8 primes for 2 <= n <= 3000 against exact D(n): {bad} mismatches")
    return bad == 0


if __name__ == "__main__":
    if sys.argv[1] == "selftest":
        sys.exit(0 if selftest() else 1)
    sys.exit(0 if run(int(sys.argv[1])) == [(1, 0, 2)] else 1)
