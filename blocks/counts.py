#!/usr/bin/env python3
"""Counts for the README: how many cases each Lean search covers.  Reads plans/*.json."""
import json, os, sys
P = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'plans')
X = 2 ** 80
def load(n): return json.load(open(os.path.join(P, n + '.json')))
def iroot(n, k):
    lo, hi = 0, 1
    while hi ** k <= n: hi *= 2
    while lo < hi - 1:
        m = (lo + hi) // 2
        if m ** k <= n: lo = m
        else: hi = m
    return lo
tot = 0
# squares
a, b = load('sqA'), load('sqB')
V = 640000000000
ca = a['I'] - a['S0']; cb = b['I'] - b['S0']
print('squares: I', a['I'], b['I'], 'S0', a['S0'], b['S0'], 'cases', ca + cb,
      'max v', 6 * (a['I'] - 1) + 1, 6 * (b['I'] - 1) + 5, '3V^2+1 >= 2^80:', 3 * V * V + 1 >= X)
print('   wheel', a['flat'], a['nested'], 'groups', len(a['groups']), 'primes', sum(len(g) for g in a['groups']) + len(a['flat']) + len(a['nested']),
      'segments', len(a['segs']), len(b['segs']))
tot += ca + cb
# block families
for k in (3, 5, 7):
    d = load('fam%d' % k)
    I = d['I']
    cases = k * k * (I - 1) - 1
    print('fam', k, 'I', I, 'I^k > 2^80:', I ** k > X, '(I-1)^k <= 2^80:', (I - 1) ** k <= X, 'cases', cases,
          'flat', d['flat'], 'groups', len(d['groups']), 'primes', len(d['flat']) + sum(len(g) for g in d['groups']))
    tot += cases
# per-index families: count (r, s, b) with b >= 1 and 4 < n = 3^r 11^s b^k + 1 <= 2^80
L = json.load(open(os.path.join(P, 'famlists.json')))
per = 0
rows = []
for ks in sorted(L, key=int):
    k = int(ks)
    if k < 11: continue
    c = 0
    for r in range(k):
        for s in range(k):
            m = 3 ** r * 11 ** s
            if m + 1 > X: continue
            B = iroot((X - 1) // m, k)
            c += B
            if r == 0 and s == 0: c -= 1      # n = 2
            if r == 1 and s == 0: c -= 1      # n = 4
    assert c == L[ks]['count'], (k, c, L[ks]['count'])
    rows.append((k, c, L[ks]))
    per += c
print('per-index exponents:', [r[0] for r in rows])
print('per-index cases', per, [(r[0], r[1]) for r in rows])
tot += per
# all n
A, Bp = load('allA'), load('allB')
c2 = A['I'] - A['S0'] + Bp['I'] - Bp['S0']
print('all n, k=2: I', A['I'], 'cases', c2, 'max n', 8 * (A['I'] - 1) + 4, 8 * (Bp['I'] - 1) + 6, '2^40+1 =', 2 ** 40 + 1)
tot += c2
odd = 0
for k in (3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37):
    d = load('all%d' % k)
    c = d['I'] - d['S0']
    odd += c
    print('all n, k=%d: I %d S0 %d cases %d flat %s nested %s groups %d segs %d' % (k, d['I'], d['S0'], c, d['flat'], d['nested'], len(d['groups']), len(d['segs'])))
print('all n, odd k total', odd)
tot += odd
print('TOTAL pairs (n, k) in the kernel searches:', tot, '= %.4g' % tot)
