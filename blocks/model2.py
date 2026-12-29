#!/usr/bin/env python3
"""Model of the bit-parallel sieve with groups of primes; mirrors the section "A sieve on whole
blocks of indices" of DerangementPowers.lean (part4_sieve.lean.txt) one to one.

Used to choose the wheel, the groups and the segments of a search, and to check beforehand that
every block ends empty.  The proof is the Lean file; this program proves nothing.
"""
import sys, time, json

def sres_table(q):
    s = [0] * q
    s[0] = 1 % q
    for r in range(q - 1):
        s[r + 1] = (1 + (q - 1) * ((r + 1) * s[r])) % q
    return s

def excl_res(k, q, c):
    return c != 0 and pow(c, (q - 1) // k, q) != 1

def surv_pat(k, q):
    s = sres_table(q)
    a = 0
    for r in range(q):
        if not excl_res(k, q, s[r]):
            a |= 1 << r
    return a

def pat_bits(g, m):
    x = 0
    for i in range(m):
        if g(i):
            x |= 1 << i
    return x

def ipat(k, f, q):
    a = surv_pat(k, q)
    return pat_bits(lambda i: (a >> (f(i) % q)) & 1, q)

def jpat(k, f, M, q):
    p = ipat(k, f, q)
    return pat_bits(lambda t: (p >> ((M * t) % q)) & 1, q)

def dbl(q, x, T):
    y = x
    for t in range(T):
        y = y | (y << (q * 2 ** t))
    return y

def log2(n):            # Nat.log2, with log2 0 = 0
    return n.bit_length() - 1 if n > 0 else 0

def tof(L, q):
    return log2(L // q) + 1

def rep_mask(k, f, M, L, q):
    T = tof(L, q)
    assert L < q * 2 ** T
    return dbl(q, jpat(k, f, M, q), T)

def group_mask(k, f, M, L, G):
    x = (1 << L) - 1
    for q in reversed(G):
        x = rep_mask(k, f, M, L, q) & x
    return x

def inv_mod(M, Q, G):
    acc = 0
    for q in G:
        acc += (pow(M % q, q - 2) % q) * (Q // q) * (pow((Q // q) % q, q - 2) % q)
    return acc % Q

def prod(L):
    p = 1
    for q in L: p *= q
    return p

def mk_entry(k, f, M, J, G):
    Q = prod(G)
    return (Q, inv_mod(M, Q, G), group_mask(k, f, M, J + Q, G))

VISIT_BYTES = 62000      # kernel memory kept per visited residue of the wheel (measured)

class Stats:
    def __init__(self):
        self.classes = 0; self.maxused = 0; self.bytes = 0; self.fail = []; self.visits = 0
        self.hist = {}; self.per_rho = {}

def class_fold(M, rho, entries, acc, st):
    used = 0
    for (Q, inv, rep) in entries:
        if acc == 0:
            return 0, used
        t0 = (rho * inv) % Q
        if (M * t0) % Q != rho % Q:
            return acc, used
        sh = rep >> t0
        acc = acc & sh
        used += 1
        st.bytes += (sh.bit_length() + acc.bit_length()) // 8 + 2
    return acc, used

def run(cfg, lo=0, hi=None, verbose=True):
    k, f, flat, nested, groups, I, S0 = (cfg[x] for x in ("k", "f", "flat", "nested", "groups", "I", "S0"))
    Md = prod(flat); M = Md * prod(nested); J = I // M + 1
    primes = flat + nested + [q for G in groups for q in G]
    assert all((q - 1) % k == 0 for q in primes) and len(set(primes)) == len(primes)
    st = Stats(); t0 = time.time()
    flat_pats = [(q, ipat(k, f, q)) for q in flat]
    wheel = []; Mc = Md
    for q in nested:
        wheel.append((q, ipat(k, f, q), Mc)); Mc *= q
    entries = [mk_entry(k, f, M, J, G) for G in groups]
    st.entry_bytes = sum(e[2].bit_length() // 8 for e in entries)
    def leaf(rho):
        s = (max(S0 - rho, 0) + (M - 1)) // M
        init = ((1 << (J - s)) - 1) << s
        before = st.bytes
        acc, used = class_fold(M, rho, entries, init, st)
        st.classes += 1
        st.hist[used] = st.hist.get(used, 0) + 1
        st.maxused = max(st.maxused, used)
        if acc != 0:
            st.fail.append((rho, used, bin(acc).count("1")))
            return False
        return True
    def rec(level, rho):
        if level == len(wheel):
            return leaf(rho)
        q, p, Mq = wheel[level]
        ok = True
        for s in range(q):
            st.visits += 1
            r2 = rho + Mq * s
            if (p >> (r2 % q)) & 1:
                if not rec(level + 1, r2):
                    ok = False
        return ok
    ok = True
    if hi is None: hi = Md
    for rho in range(lo, hi):
        b0 = st.bytes; v0 = st.visits
        st.visits += 1
        killed = any(((p >> (rho % q)) & 1) == 0 for (q, p) in flat_pats)
        if not killed and not rec(0, rho):
            ok = False
        st.per_rho[rho] = st.bytes - b0 + (st.visits - v0) * VISIT_BYTES
    if verbose:
        print(f"k={k} Md={Md} M={M} J={J} groups={len(groups)} Q={[prod(G) for G in groups]} "
              f"range=[{lo},{hi}) classes={st.classes} visits={st.visits} maxused={st.maxused} "
              f"written={st.bytes/1e9:.3f}GB entries={st.entry_bytes/1e6:.1f}MB ok={ok} fails={len(st.fail)} "
              f"time={time.time()-t0:.1f}s", flush=True)
        if st.fail: print("  first fails:", st.fail[:8])
    return ok, st

def primes_upto(n):
    s = bytearray([1]) * (n + 1); s[0:2] = b"\x00\x00"
    for i in range(2, int(n ** 0.5) + 1):
        if s[i]: s[i*i::i] = bytearray(len(s[i*i::i]))
    return [i for i in range(n + 1) if s[i]]

PRIMES = primes_upto(300000)

def main_primes(k, exclude, count):
    out = []
    for q in PRIMES:
        if q < 5 or q in exclude: continue
        if (q - 1) % k == 0:
            out.append(q)
            if len(out) == count: break
    return out

def make_groups(P, qmax):
    groups, cur, Q = [], [], 1
    for q in P:
        if cur and Q * q > qmax:
            groups.append(cur); cur, Q = [], 1
        cur.append(q); Q *= q
    if cur: groups.append(cur)
    return groups

def segments(st, Md, budget):
    """cut [0, Md) into segments whose written bytes stay below the budget"""
    segs, lo, acc = [], 0, 0
    for rho in range(Md):
        b = st.per_rho.get(rho, 0)
        if acc + b > budget and rho > lo:
            segs.append((lo, rho - lo)); lo, acc = rho, 0
        acc += b
    segs.append((lo, Md - lo))
    return segs

def cfg_sq(e, V, nflat, nnest, nmain, qfrac):
    wheel = [5, 7, 11, 13, 17, 19, 23, 29, 31]
    flat, nested = wheel[:nflat], wheel[nflat:nflat + nnest]
    I = (V - e) // 6 + 1
    M = prod(flat) * prod(nested)
    J = I // M + 1
    P = main_primes(2, set(flat + nested), nmain)
    groups = make_groups(P, max(P[0], int(J * qfrac)))
    return dict(k=2, f=(lambda w: 3 * (6 * w + e) ** 2 + 1), flat=flat, nested=nested, groups=groups,
                I=I, S0=(1 if e == 1 else 0), name=f"sq{e}")

if __name__ == "__main__":
    what = sys.argv[1]
    if what == "sq":
        e = int(sys.argv[2]); V = int(float(sys.argv[3])); nflat = int(sys.argv[4]); nnest = int(sys.argv[5])
        nmain = int(sys.argv[6]); qfrac = float(sys.argv[7]); frac = float(sys.argv[8]) if len(sys.argv) > 8 else 1.0
        cfg = cfg_sq(e, V, nflat, nnest, nmain, qfrac)
        print("groups:", cfg["groups"])
        Md = prod(cfg["flat"])
        ok, st = run(cfg, 0, max(1, int(Md * frac)))
        print("hist of groups used:", sorted(st.hist.items()))
