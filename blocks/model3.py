#!/usr/bin/env python3
"""Chooses wheel and groups for one search and runs the model (model2.py) on it.

Proves nothing: it predicts what the Lean kernel will compute and cuts the range into segments.
"""
import sys, math, json, time, itertools
sys.dont_write_bytecode = True
import model2 as m

X80 = 2 ** 80
X40 = 2 ** 40 + 1

def iroot(n, k):
    """largest b with b ** k <= n"""
    lo, hi = 0, 1
    while hi ** k <= n: hi *= 2
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if mid ** k <= n: lo = mid
        else: hi = mid
    return lo

def family(spec):
    """returns (k, f, I, S0, lean text of f, doc)"""
    kind = spec["kind"]
    if kind == "sq":
        e, V = spec["e"], int(spec["V"])
        return (2, (lambda w: 3 * (6 * w + e) ** 2 + 1), (V - e) // 6 + 1, 1 if e == 1 else 0,
                f"fun w => 3 * (6 * w + {e}) ^ 2 + 1",
                f"Squares: `n = 3 * v ^ 2 + 1` with `v = 6 * w + {e}` and `w < I`.")
    if kind == "all2":
        c, X = spec["c"], int(spec["X"])          # n = 8 i + c <= X
        return (2, (lambda i: 8 * i + c), (X - c) // 8 + 1, 1 if c == 4 else 0,
                f"fun i => 8 * i + {c}", f"Squares: all `n = 8 * i + {c}` with `i < I`.")
    if kind == "allk":
        k, X = spec["k"], int(spec["X"])          # n = i <= X
        return (k, (lambda i: i), X + 1, 3, "fun i => i", f"Exponent {k}: all `n < I`.")
    if kind == "fam":
        k, r, s, X = spec["k"], spec["r"], spec["s"], int(spec["X"])
        B = iroot(X, k)
        assert X < (B + 1) ** k
        c = 3 ** r * 11 ** s
        return (k, (lambda b: c * b ** k + 1), B + 1, 2 if (r == 0 and s == 0) else 1,
                f"fun b => 3 ^ {r} * 11 ^ {s} * b ^ {k} + 1", f"family r={r} s={s}")
    raise ValueError(kind)

_frac_cache = {}
def frac(key, k, f, q):
    if (key, q) not in _frac_cache:
        _frac_cache[(key, q)] = bin(m.ipat(k, f, q)).count("1") / q
    return _frac_cache[(key, q)]

def usable(key, k, f, qmax):
    out = []
    for q in m.PRIMES:
        if q > qmax: break
        if q < 3 or (q - 1) % k: continue
        fr = frac(key, k, f, q)
        if fr < 0.93:
            out.append((q, fr))
    return out

def eff_groups(prs, Qmax, nats_needed, small=False):
    """groups by first fit in the order of strength per bit of modulus (or simply ascending)"""
    order = sorted(prs, key=(lambda t: t[0]) if small else (lambda t: math.log(t[1]) / math.log(t[0])))
    groups = []   # [Q, nats, [primes]]
    total = 0.0
    for q, fr in order:
        if total >= nats_needed: break
        placed = False
        for g in groups:
            if g[0] * q <= Qmax:
                g[0] *= q; g[1] += -math.log(fr); g[2].append(q); placed = True; break
        if not placed:
            groups.append([q, -math.log(fr), [q]])
        total += -math.log(fr)
    if not small:
        groups.sort(key=lambda g: -g[1])
    return [sorted(g[2]) for g in groups], [g[1] for g in groups]

VISIT_SEC = 0.17e-3       # measured kernel time per visited residue of the wheel
VISIT_BYTES = 62000       # measured kernel memory per visited residue
PASS_SEC = 0.2e-3         # measured kernel overhead per class and pass
SEG_SEC = 0.7             # building the masks once per segment

def plan(spec, Mmax=400000, qfrac=0.25, wheel_max=4, cand=12, extra_nats=14.0, verbose=True,
         qcap=None, ascending=False, budget=3.0e9, flat_only=False):
    k, f, I, S0, fstr, doc = family(spec)
    key = json.dumps(spec, sort_keys=True)
    prs = usable(key, k, f, qcap if qcap else (max(2500, 700 * k) if k > 2 else 700))
    frd = dict(prs)
    strongest = sorted(prs, key=lambda t: math.log(t[1]) / math.log(t[0]))[:cand]
    best = None
    for r in range(1, wheel_max + 1):
        for sub in itertools.combinations(sorted(q for q, _ in strongest), r):
            M = m.prod(sub)
            if M > Mmax or M < 2: continue
            phi = m.prod([frd[q] for q in sub])
            J = I // M + 1
            rest = [(q, fr) for q, fr in prs if q not in sub]
            Qmax = max(min(q for q, _ in rest), int(J * qfrac))
            typ = math.log(max(J, 2)) + 1.5
            groups, nats = eff_groups(rest, Qmax, math.log(max(J, 2)) + math.log(max(M * phi, 1)) + extra_nats,
                                      small=ascending)
            cum, P = 0.0, 0
            for x in nats:
                if cum >= typ: break
                cum += x; P += 1
            written = I * phi * P / 4 * 1.1
            # every split of the wheel into a flat part (scanned) and a nested part (recursion)
            for nflat in range(0, len(sub) + 1):
                if flat_only and nflat != len(sub): continue
                for flat in itertools.combinations(sub, nflat):
                    nested = sorted((q for q in sub if q not in flat), key=lambda q: frd[q])
                    Md = m.prod(flat)
                    alive = Md * m.prod([frd[q] for q in flat])
                    visits, cur = Md, alive
                    for q in nested:
                        visits += cur * q
                        cur *= q * frd[q]
                    total = written + visits * VISIT_BYTES
                    nseg = max(1.0, total / budget)
                    if nseg > 1 and alive < 3 * nseg: continue      # not enough flat residues to cut
                    cost = visits * VISIT_SEC + written / 1e9 + M * phi * P * PASS_SEC + nseg * SEG_SEC
                    if best is None or cost < best[0]:
                        best = (cost, list(flat), nested, groups, P, phi, J, visits, written)
    cost, flat, nested, groups, P, phi, J, visits, written = best
    if verbose:
        sys.stderr.write(f"plan {spec}: flat={flat} nested={nested} phi={phi:.4f} J={J} typical passes={P} "
                         f"groups={len(groups)} visits={visits:.0f} est written={written/1e9:.1f}GB est={cost:.1f}s\n")
    return dict(k=k, f=f, flat=flat, nested=nested, groups=groups, I=I, S0=S0, fstr=fstr, doc=doc)

if __name__ == "__main__":
    spec = json.loads(sys.argv[1])
    frac_run = float(sys.argv[2]) if len(sys.argv) > 2 else 0.0
    cfg = plan(spec, **spec.get("opts", {}))
    print("flat", cfg["flat"], "nested", cfg["nested"], "I", cfg["I"], "S0", cfg["S0"])
    print("groups", cfg["groups"])
    if frac_run > 0:
        Md = m.prod(cfg["flat"])
        ok, st = m.run(cfg, 0, max(1, int(Md * frac_run)))
        print("hist of groups used:", sorted(st.hist.items()))
