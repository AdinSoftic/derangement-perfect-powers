#!/usr/bin/env python3
"""Prime lists for the per-index search of the families n = 3^r 11^s b^k + 1 <= X, k prime."""
import sys, json
sys.dont_write_bytecode = True
import model2 as m, model3 as p

X = 2 ** 80
out = {}
for k in [q for q in m.PRIMES if 7 <= q <= 79]:
    B = p.iroot(X, k)
    assert B ** k <= X < (B + 1) ** k
    ns = set()
    for r in range(k):
        c3 = 3 ** r
        if c3 + 1 > X: break
        for s in range(k):
            c = c3 * 11 ** s
            if c + 1 > X: break
            for b in range(1, B + 1):
                n = c * b ** k + 1
                if n > X: break
                if n > 4: ns.add(n)
    rem = sorted(ns)
    total = len(rem)
    W = []
    for q in m.PRIMES:
        if q < 5 or (q - 1) % k: continue
        st = m.sres_table(q)
        e = (q - 1) // k
        kill = [n for n in rem if st[n % q] != 0 and pow(st[n % q], e, q) != 1]
        if kill:
            W.append(q)
            ks = set(kill)
            rem = [n for n in rem if n not in ks]
        if not rem: break
    assert not rem
    out[k] = dict(B=B, W=W, count=total)
    print(k, "B", B, "indices", total, "W", W, flush=True)
json.dump(out, open("plans/famlists.json", "w"))
