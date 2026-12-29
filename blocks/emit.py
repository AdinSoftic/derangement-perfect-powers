#!/usr/bin/env python3
"""Writes the Lean text of the searches from the saved plans (plans/*.json)."""
import sys, json
sys.dont_write_bytecode = True

X80 = 2 ** 80
X40 = 2 ** 40 + 1

def load(name):
    return json.load(open(f"plans/{name}.json"))

def lean_list(L):
    return "[" + ", ".join(str(x) for x in L) + "]"

def wrap(s, width=98, indent="    "):
    out, line = [], ""
    for tok in s.split(" "):
        if len(line) + len(tok) + 1 > width and line:
            out.append(line); line = indent + tok
        else:
            line = tok if not line else line + " " + tok
    out.append(line)
    return "\n".join(out)

def cfg_block(P, doc):
    """definition, side conditions, segments and the joined run of one search"""
    name = P["name"]
    groups = "[" + ", ".join(lean_list(G) for G in P["groups"]) + "]"
    t = (f"/-- {doc} -/\n"
         f"def {name} : Cfg where\n"
         f"  k := {P['k']}\n"
         f"  f := {P['fstr']}\n"
         f"  flat := {lean_list(P['flat'])}\n"
         f"  nested := {lean_list(P['nested'])}\n"
         f"  groups := {wrap(groups)}\n"
         f"  I := {P['I']}\n"
         f"  S0 := {P['S0']}\n\n")
    t += f"theorem {name}_Md : {name}.Md = {P['Md']} := by decide +kernel\n\n"
    t += f"theorem {name}_side : {name}.side = true := by decide +kernel\n\n"
    t += f"theorem {name}_prime : ∀ q ∈ {name}.primes, q.Prime := by\n  norm_num [Cfg.primes, {name}]\n\n"
    segs = P["segs"]
    hi = 0
    for idx, (lo, ln) in enumerate(segs):
        assert lo == hi
        hi = lo + ln
        t += f"theorem {name}_s{idx} : {name}.seg {lo} {ln} = true := by decide +kernel\n"
    assert hi == P["Md"]
    t += f"\ntheorem {name}_run : ∀ ρ, ρ < {name}.Md → {name}.top ρ = true := by\n  rw [{name}_Md]\n"
    t += f"  have h0 := Cfg.seg_first {name}_s0\n"
    for idx in range(1, len(segs)):
        t += f"  have h{idx} := Cfg.seg_step h{idx-1} {name}_s{idx}\n"
    t += f"  exact h{len(segs)-1}\n"
    return t

def sec_squares(V):
    A, B = load("sqA"), load("sqB")
    t = f"""/-! ### Squares: `n = 3 * v ^ 2 + 1` with `v ≡ ±1 (mod 6)` and `1 < v ≤ {V}`

Two searches of the kind above, one for `v = 6 * w + 1` and one for `v = 6 * w + 5`; the index
is `w`.  The first leaves out `w = 0`, which is `n = 4`. -/

theorem sq_family_even (w e : ℕ) (he : e % 2 = 1) : (3 * (6 * w + e) ^ 2 + 1) % 2 = 0 := by
  have h1 : (6 * w + e) % 2 = 1 := by omega
  have h2 : (6 * w + e) ^ 2 % 2 = 1 := by rw [Nat.pow_mod, h1]
  omega

"""
    t += cfg_block(A, "Squares, `v = 6 * w + 1`.") + "\n"
    t += cfg_block(B, "Squares, `v = 6 * w + 5`.") + "\n"
    t += f"""/-- **The square search up to `v = {V}`, checked by Lean.**  It covers
`n = 3 * v ^ 2 + 1 ≤ 2 ^ 80`. -/
theorem squareSearch_lean : SquareSearch {V} := by
  intro v a hv1 hvV hv6
  rcases hv6 with h1 | h5
  · have hv : 6 * (v / 6) + 1 = v := by omega
    have key := Cfg.sound sqA sqA_prime (Cfg.mod_of_side sqA_side)
      (fun q _ i => par_of_even (sq_family_even i 1 rfl))
      (fun q x y hxy => ((((Nat.ModEq.mul_left 6 hxy).add_right 1).pow 2).mul_left 3).add_right 1)
      sqA_run (i := v / 6) (by show 1 ≤ v / 6; omega) (by show v / 6 < {A['I']}; omega) a
    have key' : numDerangements (3 * (6 * (v / 6) + 1) ^ 2 + 1) ≠ a ^ 2 := key
    rwa [hv] at key'
  · have hv : 6 * (v / 6) + 5 = v := by omega
    have key := Cfg.sound sqB sqB_prime (Cfg.mod_of_side sqB_side)
      (fun q _ i => par_of_even (sq_family_even i 5 rfl))
      (fun q x y hxy => ((((Nat.ModEq.mul_left 6 hxy).add_right 5).pow 2).mul_left 3).add_right 1)
      sqB_run (i := v / 6) (by show 0 ≤ v / 6; omega) (by show v / 6 < {B['I']}; omega) a
    have key' : numDerangements (3 * (6 * (v / 6) + 5) ^ 2 + 1) ≠ a ^ 2 := key
    rwa [hv] at key'
"""
    return t

def is_prime(n):
    if n < 2: return False
    i = 2
    while i * i <= n:
        if n % i == 0: return False
        i += 1
    return True

BLOCK_K = (3, 5, 7)

def sec_odd():
    lists = json.load(open("plans/famlists.json"))
    t = """/-! ### Odd prime exponents `k ≤ 79`: `n = 3 ^ r * 11 ^ s * b ^ k + 1 ≤ 2 ^ 80`

For `k = 3, 5, 7` the searches run on blocks of indices (`famAll`), for `11 ≤ k ≤ 79` index by
index (`famLoop`). -/

/-- The test for one index `n = c * b ^ k + 1`, where `c = 3 ^ r * 11 ^ s`: it is above `X`, or
at most 4, or excluded by a modulus.  The comparison with `X` is made before `n` is formed. -/
def famStep (k : ℕ) (W : List ℕ) (X c b : ℕ) : Bool :=
  decide ((X - 1) / b ^ k < c) ||
    withVal (c * b ^ k + 1) fun n => decide (n ≤ 4) || exclAny k W n

/-- `famStep` for all `r, s < k` and all `b ≤ B`. -/
def famLoop (k : ℕ) (W : List ℕ) (X B : ℕ) : Bool :=
  allBelow (fun r => allBelow (fun s => withVal (3 ^ r * 11 ^ s) fun c =>
    allBelow (fun b => famStep k W X c b) (B + 1)) k) k

theorem famLoop_sound {k X B : ℕ} {W : List ℕ} (hW : ∀ q ∈ W, q.Prime) (hB : X < (B + 1) ^ k)
    (h : famLoop k W X B = true) {r s b a : ℕ} (hr : r < k) (hs : s < k)
    (hX : 3 ^ r * 11 ^ s * b ^ k + 1 ≤ X)
    (hD : numDerangements (3 ^ r * 11 ^ s * b ^ k + 1) = a ^ k) :
    3 ^ r * 11 ^ s * b ^ k + 1 ≤ 4 := by
  have hb : b < B + 1 := by
    by_contra hb
    have h1 : (B + 1) ^ k ≤ b ^ k := Nat.pow_le_pow_left (by omega) k
    have h2 : b ^ k ≤ 3 ^ r * 11 ^ s * b ^ k := Nat.le_mul_of_pos_left _ (by positivity)
    omega
  rw [famLoop] at h
  have h1 := allBelow_spec h r hr
  have h2 := allBelow_spec h1 s hs
  rw [withVal_eq] at h2
  have h3 := allBelow_spec h2 b hb
  simp only [famStep, withVal_eq, Bool.or_eq_true, decide_eq_true_eq] at h3
  rcases h3 with hlt | hle | hex
  · rcases Nat.eq_zero_or_pos (b ^ k) with h0 | hpos
    · rw [h0, Nat.mul_zero]
      norm_num
    · have h4 := (Nat.div_lt_iff_lt_mul hpos).mp hlt
      omega
  · exact hle
  · exact absurd hD (not_pow_of_exclAny hW hex a)

"""
    for k in BLOCK_K:
        P = load(f"fam{k}")
        assert P["nested"] == [] and X80 < P["I"] ** k
        groups = "[" + ", ".join(lean_list(G) for G in P["groups"]) + "]"
        t += f"def F{k} : List ℕ := {lean_list(P['flat'])}\n\n"
        t += wrap(f"def G{k} : List (List ℕ) := {groups}", indent="  ") + "\n\n"
        t += f"theorem FG{k}_prime : ∀ q ∈ F{k} ++ G{k}.flatten, q.Prime := by\n  norm_num [F{k}, G{k}]\n\n"
        t += f"theorem FG{k}_mod : ∀ q ∈ F{k} ++ G{k}.flatten, (q - 1) % {k} = 0 := by decide +kernel\n\n"
        t += f"theorem fam{k} : famAll {k} F{k} G{k} {P['I']} = true := by decide +kernel\n\n"
    ks = sorted(int(k) for k in lists if int(k) not in BLOCK_K)
    for k in ks:
        L = lists[str(k)]
        assert X80 < (L["B"] + 1) ** k
        t += wrap(f"def W{k} : List ℕ := {lean_list(L['W'])}", indent="  ") + "\n\n"
        t += f"theorem W{k}_prime : ∀ q ∈ W{k}, q.Prime := by\n  norm_num [W{k}]\n\n"
        t += f"theorem fam{k} : famLoop {k} W{k} {X80} {L['B']} = true := by decide +kernel\n\n"
    t += """/-- **The search for odd prime exponents `k ≤ 79` up to `2 ^ 80`, checked by Lean.** -/
theorem oddSearch_lean {k r s b a : ℕ} (hk : k.Prime) (hk2 : k ≠ 2) (hk79 : k ≤ 79) (hr : r < k)
    (hs : s < k) (hX : 3 ^ r * 11 ^ s * b ^ k + 1 ≤ 2 ^ 80)
    (hD : numDerangements (3 ^ r * 11 ^ s * b ^ k + 1) = a ^ k) :
    3 ^ r * 11 ^ s * b ^ k + 1 ≤ 4 := by
"""
    t += f"  have hX' : 3 ^ r * 11 ^ s * b ^ k + 1 ≤ {X80} := le_trans hX (by norm_num)\n"
    t += "  have hk1 := hk.two_le\n  interval_cases k\n"
    for k in range(2, 80):
        if k == 2:
            t += "  · exact absurd rfl hk2\n"
        elif k in BLOCK_K:
            t += (f"  · exact famAll_sound (by norm_num) (by norm_num) FG{k}_prime FG{k}_mod (by norm_num)\n"
                  f"      fam{k} hr hs hX' hD\n")
        elif is_prime(k):
            t += f"  · exact famLoop_sound W{k}_prime (by norm_num) fam{k} hr hs hX' hD\n"
        else:
            t += "  · exact absurd hk (by norm_num)\n"
    return t

ODD = [3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37]

def sec_all():
    A, B = load("allA"), load("allB")
    t = """/-! ## All `n ≤ 2 ^ 40 + 1`, for the exponents with a prime factor `≤ 37`

The same search on blocks, now over all indices `n` and not only over the families: for squares
`n = 8 * i + 4` and `n = 8 * i + 6` (`mod_eight_of_sq`), for an odd prime `k ≤ 37` all `n`.
Nothing is assumed about the primes `p ∣ 1! + ⋯ + (p-1)!`. -/

"""
    t += cfg_block(A, "Squares, `n = 8 * i + 4`; left out is `i = 0`, which is `n = 4`.") + "\n"
    t += cfg_block(B, "Squares, `n = 8 * i + 6`.") + "\n"
    t += f"""/-- **`D(n)` is not a square for `4 < n ≤ 2 ^ 40 + 1`.**  No hypothesis. -/
theorem not_sq_le_two_pow_forty {{n a : ℕ}} (hn : 4 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 2 := by
  have hX' : n ≤ {X40} := le_trans hnX (by norm_num)
  rcases Nat.even_or_odd n with he | ho
  · intro h
    rcases mod_eight_of_sq (by omega) he h with h8 | h8
    · have hv : 8 * (n / 8) + 4 = n := by omega
      have key := Cfg.sound allA allA_prime (Cfg.mod_of_side allA_side)
        (fun q _ i => par_of_even (by show (8 * i + 4) % 2 = 0; omega))
        (fun q x y hxy => Nat.ModEq.add_right 4 (Nat.ModEq.mul_left 8 hxy))
        allA_run (i := n / 8) (by show 1 ≤ n / 8; omega) (by show n / 8 < {A['I']}; omega) a
      have key' : numDerangements (8 * (n / 8) + 4) ≠ a ^ 2 := key
      rw [hv] at key'
      exact key' h
    · have hv : 8 * (n / 8) + 6 = n := by omega
      have key := Cfg.sound allB allB_prime (Cfg.mod_of_side allB_side)
        (fun q _ i => par_of_even (by show (8 * i + 6) % 2 = 0; omega))
        (fun q x y hxy => Nat.ModEq.add_right 6 (Nat.ModEq.mul_left 8 hxy))
        allB_run (i := n / 8) (by show 0 ≤ n / 8; omega) (by show n / 8 < {B['I']}; omega) a
      have key' : numDerangements (8 * (n / 8) + 6) ≠ a ^ 2 := key
      rw [hv] at key'
      exact key' h
  · exact not_sq_of_odd (by omega) ho

"""
    for k in ODD:
        P = load(f"all{k}")
        assert P["I"] == X40 + 1 and P["S0"] == 3
        t += cfg_block(P, f"Exponent {k}, all `n`; left out are `n = 0, 1, 2`.") + "\n"
        t += f"""theorem all{k}_sound {{n a : ℕ}} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ {k} := by
  have hX' : n ≤ {X40} := le_trans hnX (by norm_num)
  exact Cfg.sound all{k} all{k}_prime (Cfg.mod_of_side all{k}_side)
    (fun q hq i => par_of_odd_exponent (k := {k}) (by norm_num) (by norm_num) (all{k}_prime q hq)
      (Cfg.mod_of_side all{k}_side q hq))
    (fun q x y hxy => hxy) all{k}_run (i := n) (by show 3 ≤ n; omega)
    (by show n < {X40 + 1}; omega) a

"""
    t += """/-- **`D(n)` is not a `k`-th power for a prime `k ≤ 37` and `4 < n ≤ 2 ^ 40 + 1`.**
No hypothesis. -/
theorem not_prime_pow_le_two_pow_forty {n a k : ℕ} (hk : k.Prime) (hk37 : k ≤ 37) (hn : 4 < n)
    (hnX : n ≤ 2 ^ 40 + 1) : numDerangements n ≠ a ^ k := by
  have hk1 := hk.two_le
  interval_cases k
"""
    for k in range(2, 38):
        if k == 2:
            t += "  · exact not_sq_le_two_pow_forty hn hnX\n"
        elif k in ODD:
            t += f"  · exact all{k}_sound (by omega) hnX\n"
        else:
            t += "  · exact absurd hk (by norm_num)\n"
    return t

if __name__ == "__main__":
    what = sys.argv[1]
    if what == "squares": print(sec_squares(int(sys.argv[2])))
    elif what == "odd": print(sec_odd())
    elif what == "all": print(sec_all())
