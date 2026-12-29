#!/usr/bin/env python3
"""Plans one search, runs the model on the whole range, saves lists and segments as JSON."""
import sys, json, time
sys.dont_write_bytecode = True
import model2 as m, model3 as p

def one(name, spec, budget):
    t0 = time.time()
    extra = 14.0
    while True:
        cfg = p.plan(spec, extra_nats=extra, budget=budget * 1e9, **spec.get("opts", {}))
        Md = m.prod(cfg["flat"])
        if spec["kind"] == "fam":
            k = spec["k"]; ok = True; written = 0; classes = 0; maxused = 0; segs = [(0, Md)]
            for r in range(k):
                for s in range(k):
                    sp = dict(spec, r=r, s=s)
                    kk, f, I, S0, fstr, doc = p.family(sp)
                    c2 = dict(cfg, f=f, S0=S0); assert I == cfg["I"]
                    o, st = m.run(c2, 0, Md, verbose=False)
                    ok = ok and o; written += st.bytes; classes += st.classes
                    maxused = max(maxused, st.maxused)
                    if not o: sys.stderr.write(f"  fail r={r} s={s}: {st.fail[:3]}\n")
        else:
            ok, st = m.run(cfg, 0, Md, verbose=False)
            written, classes, maxused = st.bytes, st.classes, st.maxused
            segs = m.segments(st, Md, budget * 1e9)
            if not ok: sys.stderr.write(f"  fail: {st.fail[:3]}\n")
        if ok and maxused <= len(cfg["groups"]) - 1:
            break
        extra += 6.0
        if extra > 50: raise SystemExit(f'{name}: no plan found')
        sys.stderr.write(f"{name}: retry with more groups (ok={ok} maxused={maxused} of {len(cfg['groups'])})\n")
    out = dict(name=name, spec=spec, k=cfg["k"], fstr=cfg["fstr"], doc=cfg["doc"], flat=cfg["flat"],
               nested=cfg["nested"], groups=cfg["groups"], I=cfg["I"], S0=cfg["S0"], Md=Md, segs=segs,
               classes=classes, maxused=maxused, written=written, ok=ok, model_seconds=time.time() - t0,
               visits=(st.visits if spec["kind"] != "fam" else 0))
    json.dump(out, open(f"plans/{name}.json", "w"))
    sys.stderr.write(f"{name}: flat={cfg['flat']} nested={cfg['nested']} visits={out['visits']} classes={classes} maxused={maxused}/{len(cfg['groups'])} "
                     f"written={written/1e9:.2f}GB segs={len(segs)} ok={ok} t={time.time()-t0:.0f}s\n")

if __name__ == "__main__":
    budget = float(sys.argv[1])
    for arg in sys.argv[2:]:
        name, spec = arg.split("=", 1)
        one(name, json.loads(spec), budget)
