import Mathlib.Tactic
import Mathlib.Combinatorics.Derangements.Finite
import Mathlib.NumberTheory.Padics.PadicVal.Basic

/-!
# Perfect powers among the derangement numbers (OEIS A000166)

Produced by an AI assistant (Claude, Anthropic) in December 2026.  Some declarations, among
them `signedD`, `signedMod` and `factorialBlock`, go back to an earlier AI model in the same
project (Qwen, run locally).  No mathematician has refereed this file.  Licence: Apache
License 2.0.

`numDerangements n` is Mathlib's name for the number `D(n)` of permutations of `n` points
without a fixed point: 1, 0, 1, 2, 9, 44, 265, ...

Write `F(q) = 1! + 2! + ⋯ + (q-1)!`.  A prime `p` divides `F(p)` exactly when `p` is a term
of OEIS A057245; the known such primes are 3 and 11.

## Results

* `not_perfect_power_le_two_pow_twenty` (Theorem 1): `D(n)` is not a perfect power for
  `4 < n ≤ 2 ^ 20 + 1 = 1048577`.  No hypothesis.
  `eq_four_of_perfect_power_le_two_pow_twenty` is the same statement in the form of the
  conjecture.
* `not_perfect_power_le_two_pow_forty` (Theorem 2): if 3 and 11 are the only primes
  `p ≤ 2 ^ 40` with `p ∣ F(p)`, then `D(n)` is not a perfect power for `4 < n ≤ 2 ^ 40 + 1`.
  The hypothesis is a published computation.  Nothing else is assumed: the searches that the
  proof needs are carried out by the Lean kernel in this file.
  `eq_four_of_perfect_power` is the same statement in the form of the conjecture, and
  `not_perfect_power_of_table` is the same statement for a table up to any `B < 2 ^ 80`.
* `main_statement` (Theorem 3): under the same hypothesis and the hypothesis
  `FamilySearch 97 (10 ^ 28)`, if `4 < n ≤ 10 ^ 28` and `D(n) = a ^ k` with `k ≥ 2`, then
  `n - 1` is divisible by a prime `p > 2 ^ 40` with `p ∣ F(p)`.
* `perfect_power_requires_new_prime` (Theorem 4): if `4 < n ≤ 2 ^ 80` and `D(n) = a ^ k` with
  `k ≥ 2`, then `n - 1` is divisible by a prime `p > 2 ^ 20` with `p ∣ F(p)`.  No hypothesis.
  Under the hypothesis of Theorem 2 the prime is above `2 ^ 40`
  (`perfect_power_requires_prime_above_two_pow_forty`); this is Theorem 3 up to
  `2 ^ 80 ≈ 1.2 * 10 ^ 24` without `FamilySearch`.
* `not_pow_of_small_prime_factor` (Theorem 5): for `4 < n ≤ 2 ^ 40 + 1` the number `D(n)` is
  not a `k`-th power for any `k` that has a prime factor `≤ 37`.  No hypothesis.

## Proved here without any hypothesis

* `dvd_cofactor_iff`: if `n ≥ 2` and `q ∣ n - 1`, then `q ∣ D(n-2) + D(n-1)` if and only if
  `q ∣ F(q)`.
* `padicValNat_numDerangements`: if the prime `p` divides `n - 1` and `p ∤ F(p)`,
  then `v_p(D(n)) = v_p(n - 1)`.
* `dvd_padicValNat_of_eq_pow`: if moreover `D(n) = a ^ k`, then `k ∣ v_p(n - 1)`.
* `eq_pow_dichotomy`: if `D(n) = a ^ k` with `n ≥ 2` and `k ≥ 1`, then `n - 1` is divisible by
  a prime `p ∉ {3, 11}` with `p ∣ F(p)`, or `n = 3 ^ r * 11 ^ s * b ^ k + 1` with `r, s < k`.
* `large_exponent`: if `D(n) = a ^ k` with `100 < n < 2 ^ k`, then `n - 1` is divisible by
  a prime `p ∉ {3, 11}` with `p ∣ F(p)`.
* `square_shape`: if `D(n)` is a square and `n > 4`, then `n - 1` is divisible by a prime
  `p ∉ {3, 11}` with `p ∣ F(p)`, or `n = 3 * v ^ 2 + 1` with `v ≡ ±1 (mod 6)`.
* `tableUpTo_two_pow_twenty`: 3 and 11 are the only primes `p ≤ 2 ^ 20` with `p ∣ F(p)`.
* `small_range`: `D(n)` is not a perfect power for `4 < n ≤ 100`.
* `squareSearch_lean`: `D(3 * v ^ 2 + 1)` is not a square for `1 < v ≤ 640000000000`,
  `v ≡ ±1 (mod 6)`.  They include every index `n = 3 * v ^ 2 + 1 ≤ 2 ^ 80` of this form
  (`v ≤ 634803334273`).
* `oddSearch_lean`: for an odd prime `k ≤ 79` and `r, s < k`, no index
  `n = 3 ^ r * 11 ^ s * b ^ k + 1` with `4 < n ≤ 2 ^ 80` gives a `k`-th power.
* `not_sq_le_two_pow_forty` and `not_prime_pow_le_two_pow_forty`: for `4 < n ≤ 2 ^ 40 + 1`
  the number `D(n)` is not a square, and not a `k`-th power for an odd prime `k ≤ 37`.

## Hypotheses

The file proves `TableUpTo (2 ^ 20)` and `SquareSearch 640000000000`.  It does NOT prove
`TableUpTo (2 ^ 40)` and `FamilySearch 97 (10 ^ 28)`, the hypotheses of Theorems 2 and 3.

* `TableUpTo B`: 3 and 11 are the only primes `p ≤ B` with `p ∣ F(p)`.  Proved here for
  `B = 2 ^ 20`.  For `B = 2 ^ 40` this is a published computation (Andrejić and Tatarevic
  2016; Andrejić, Bostan and Tatarevic 2021).  It is the only hypothesis of Theorem 2.
* `FamilySearch K X`: for every prime `k ≤ K` and all `r, s < k`, no index
  `n = 3 ^ r * 11 ^ s * b ^ k + 1` with `4 < n ≤ X` gives a `k`-th power.  For `K = 97`,
  `X = 10 ^ 28` this is the output of the search program `family_sieve.c`.  Used in Theorem 3
  only.
* `SquareSearch V`: for `1 < v ≤ V` with `v ≡ ±1 (mod 6)`, `D(3 * v ^ 2 + 1)` is not a square.
  Proved here for `V = 640000000000`.  For `V = 10 ^ 14` it is the output of the program
  `square_family/k3_bitsieve.c`; `square_requires_large_prime` says what follows from it.

## Earlier work

The statements of the first sections are not new.  The transfer of valuations is due to
P. Miska (J. Number Theory 163 (2016), 114-145, arXiv:1508.01987).  In Lean these statements
are in the public proof tree of this problem at Left to Solve (lefttosolve.com, problem
`oeis-a000166`):

* reduction `R1` by Heart-galaxy (27 Nov 2026): the period of the signed sequence, the
  transfer of valuations, odd `n`, and `n` modulo 8 for squares.  The proofs of
  `factorization_numDerangements` and `dvd_factorization_of_eq_pow` below follow that file;
* reduction `R1.H2.R1` by davidNbreslauer (1 Dec 2026), with the proof of its step `H1` by
  Zauberio: for squares, the conditions modulo `n - 3` and `n - 5`;
* reduction file `R1.H2.R2` (committed by craftsoldier, 1 Dec 2026) and reduction
  `R1.H3.R1.H2.R1` by Deldor14 (12 Dec 2026): the exact powers of 3 and 11 in `D(n)` when
  `27 ∣ n - 1` or `121 ∣ n - 1`; reduction `R1.H3.R3` by joe-salamy (4 Dec 2026): the same
  for 11;
* reduction `R1.H3.R1` by perturbedmuffin (1 Dec 2026): the form
  `n = 3 ^ r * 11 ^ s * b ^ k + 1` for odd prime `k`;
* reduction `R1.H3.R4` by joe-salamy-2 (2 Dec 2026): the exponents with `n < 2 ^ k`.

The searches and the table that the Lean kernel checks have predecessors there as well; they
are named in the sections that contain them.

## How to check

Lean 4.33.1 and Mathlib v4.33.1: `lake env lean DerangementPowers.lean` inside a project
that depends on Mathlib.  The check takes about six minutes, most of it for the
`decide +kernel` computations, and 12 GB of memory.  The axiom reports printed at the
end must name only `propext`, `Classical.choice` and `Quot.sound`.

The three imports are a part of Mathlib.  `import Mathlib` in their place works as well and
needs about 3 GB more memory.
-/

-- The kernel checks of this file run one after the other, so that the memory of one large
-- computation is free again before the next one starts.
set_option Elab.async false

namespace DerangementPowers

/-! ## The signed sequence `S(n) = (-1)^n D(n)` and its residues -/

/-- `signedD n = (-1) ^ n * D(n)`; it satisfies `S(0) = 1`, `S(n+1) = 1 - (n+1) * S(n)`. -/
def signedD : ℕ → ℤ
  | 0 => 1
  | n + 1 => 1 - ((n : ℤ) + 1) * signedD n

theorem signedD_eq (n : ℕ) : signedD n = (-1 : ℤ) ^ n * (numDerangements n : ℤ) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [signedD, ih, numDerangements_succ, pow_succ]
    rcases neg_one_pow_eq_or (R := ℤ) n with h | h <;> simp only [h] <;> ring

/-- The residue of `signedD n` modulo `q`. -/
def signedMod (q n : ℕ) : ZMod q := (signedD n : ZMod q)

theorem signedMod_zero (q : ℕ) : signedMod q 0 = 1 := by
  simp only [signedMod, signedD, Int.cast_one]

theorem signedMod_succ (q n : ℕ) :
    signedMod q (n + 1) = 1 - ((n : ZMod q) + 1) * signedMod q n := by
  simp only [signedMod, signedD, Int.cast_sub, Int.cast_one, Int.cast_mul, Int.cast_add,
    Int.cast_natCast]

/-- Modulo `q` the signed sequence has period `q`. -/
theorem signedMod_period {q : ℕ} (hq : 0 < q) (n : ℕ) :
    signedMod q (n + q) = signedMod q n := by
  induction n with
  | zero =>
    have hz : ((q - 1 : ℕ) : ZMod q) + 1 = 0 := by
      calc
        ((q - 1 : ℕ) : ZMod q) + 1 = ((q - 1 + 1 : ℕ) : ZMod q) := by simp
        _ = 0 := by rw [show q - 1 + 1 = q by omega, ZMod.natCast_self]
    rw [show 0 + q = (q - 1) + 1 by omega, signedMod_succ, hz, zero_mul, sub_zero,
      signedMod_zero]
  | succ n ih =>
    rw [show n.succ + q = (n + q) + 1 by omega, signedMod_succ, ih, signedMod_succ]
    simp only [Nat.cast_add, ZMod.natCast_self, add_zero]

theorem signedMod_add_mul {q : ℕ} (hq : 0 < q) (n t : ℕ) :
    signedMod q (n + q * t) = signedMod q n := by
  induction t with
  | zero => simp
  | succ t ih => rw [Nat.mul_succ, ← Nat.add_assoc, signedMod_period hq, ih]

theorem signedMod_sub_step {q j : ℕ} (hj : j + 1 < q) :
    signedMod q (q - 1 - j) = 1 + ((j : ZMod q) + 1) * signedMod q (q - 1 - (j + 1)) := by
  have hs : q - 1 - j = (q - 1 - (j + 1)) + 1 := by omega
  rw [hs, signedMod_succ]
  have hadd : q - 1 - (j + 1) + (j + 2) = q := by omega
  have hcast := congrArg (fun x : ℕ => (x : ZMod q)) hadd
  push_cast at hcast
  rw [ZMod.natCast_self] at hcast
  have hneg : ((q - 1 - (j + 1) : ℕ) : ZMod q) + 1 = -((j : ZMod q) + 1) := by
    linear_combination hcast
  rw [hneg]
  ring

theorem signedMod_partial_sum {q j : ℕ} (hj : j < q) :
    signedMod q (q - 1) =
      (∑ i ∈ Finset.range j, (i.factorial : ZMod q)) +
        (j.factorial : ZMod q) * signedMod q (q - 1 - j) := by
  induction j with
  | zero => simp
  | succ j ih =>
    rw [ih (by omega), Finset.sum_range_succ, Nat.factorial_succ, Nat.cast_mul,
      signedMod_sub_step (by omega : j + 1 < q)]
    push_cast
    ring

/-- `S(q-1) ≡ 0! + 1! + ⋯ + (q-1)!` modulo `q`. -/
theorem signedMod_pred {q : ℕ} (hq : 0 < q) :
    signedMod q (q - 1) = ∑ i ∈ Finset.range q, (i.factorial : ZMod q) := by
  have h := signedMod_partial_sum (by omega : q - 1 < q)
  rw [Nat.sub_self, signedMod_zero, mul_one] at h
  have hs := Finset.sum_range_succ (f := fun i : ℕ => (i.factorial : ZMod q)) (q - 1)
  rw [show q - 1 + 1 = q by omega] at hs
  exact h.trans hs.symm

/-! ## The cofactor `D(n-2) + D(n-1)` of `D(n) = (n-1) * (D(n-2) + D(n-1))` -/

/-- `q` divides `1! + 2! + ⋯ + (q-1)!`.  For a prime `q` this says that `q` is a term of
OEIS A057245. -/
def DvdFactorialSum (q : ℕ) : Prop := q ∣ ∑ i ∈ Finset.Ico 1 q, i.factorial

instance (q : ℕ) : Decidable (DvdFactorialSum q) := by
  unfold DvdFactorialSum
  infer_instance

/-- If `q ∣ m + 1`, then `D(m) + D(m+1) ≡ (-1)^m * (1! + 2! + ⋯ + (q-1)!)` modulo `q`. -/
theorem cofactor_cast {q m : ℕ} (hq : 0 < q) (hdvd : q ∣ m + 1) :
    ((numDerangements m + numDerangements (m + 1) : ℕ) : ZMod q) =
      (-1) ^ m * ((∑ i ∈ Finset.Ico 1 q, i.factorial : ℕ) : ZMod q) := by
  obtain ⟨t, ht⟩ := hdvd
  have ht0 : 0 < t := by
    rcases Nat.eq_zero_or_pos t with h | h
    · rw [h, mul_zero] at ht
      omega
    · exact h
  have h1 : signedMod q (m + 1) = 1 := by
    have h := signedMod_add_mul hq 0 t
    rwa [zero_add, ← ht, signedMod_zero] at h
  have h0 : signedMod q m = signedMod q (q - 1) := by
    have hqt : q * t = q * (t - 1) + q := by
      conv_lhs => rw [show t = (t - 1) + 1 by omega, Nat.mul_succ]
    have hm : m = (q - 1) + q * (t - 1) := by omega
    calc
      signedMod q m = signedMod q ((q - 1) + q * (t - 1)) := congrArg (signedMod q) hm
      _ = signedMod q (q - 1) := signedMod_add_mul hq _ _
  have hD0 : (numDerangements m : ZMod q) = (-1) ^ m * signedMod q m := by
    simp only [signedMod, signedD_eq, Int.cast_mul, Int.cast_pow, Int.cast_neg, Int.cast_one,
      Int.cast_natCast]
    rcases neg_one_pow_eq_or (R := ZMod q) m with h | h <;> simp [h]
  have hD1 : (numDerangements (m + 1) : ZMod q) = -((-1) ^ m * signedMod q (m + 1)) := by
    simp only [signedMod, signedD_eq, Int.cast_mul, Int.cast_pow, Int.cast_neg, Int.cast_one,
      Int.cast_natCast, pow_succ]
    rcases neg_one_pow_eq_or (R := ZMod q) m with h | h <;> simp [h]
  have hsum : (∑ i ∈ Finset.range q, (i.factorial : ZMod q)) =
      1 + ((∑ i ∈ Finset.Ico 1 q, i.factorial : ℕ) : ZMod q) := by
    rw [Finset.range_eq_Ico, Finset.sum_eq_sum_Ico_succ_bot hq]
    simp
  rw [Nat.cast_add, hD0, hD1, h1, h0, signedMod_pred hq, hsum]
  ring

/-- **The cofactor lemma.**  If `q ∣ m + 1`, then `q` divides `D(m) + D(m+1)` if and only if
`q` divides `1! + 2! + ⋯ + (q-1)!`. -/
theorem dvd_cofactor_iff' {q m : ℕ} (hq : 0 < q) (hdvd : q ∣ m + 1) :
    q ∣ numDerangements m + numDerangements (m + 1) ↔ DvdFactorialSum q := by
  unfold DvdFactorialSum
  rw [← ZMod.natCast_eq_zero_iff, ← ZMod.natCast_eq_zero_iff, cofactor_cast hq hdvd]
  rcases neg_one_pow_eq_or (R := ZMod q) m with h | h <;> simp [h]

/-- `D(n) = (n-1) * (D(n-2) + D(n-1))` for `n ≥ 2`. -/
theorem numDerangements_eq_mul_cofactor {n : ℕ} (hn : 2 ≤ n) :
    numDerangements n = (n - 1) * (numDerangements (n - 2) + numDerangements (n - 1)) := by
  obtain ⟨m, rfl⟩ : ∃ m, n = m + 2 := ⟨n - 2, by omega⟩
  simpa using numDerangements_add_two m

/-- The cofactor lemma in terms of `n`: if `q ∣ n - 1` (`n ≥ 2`), then `q ∣ D(n-2) + D(n-1)`
if and only if `q ∣ 1! + 2! + ⋯ + (q-1)!`. -/
theorem dvd_cofactor_iff {q n : ℕ} (hq : 0 < q) (hn : 2 ≤ n) (hdvd : q ∣ n - 1) :
    q ∣ numDerangements (n - 2) + numDerangements (n - 1) ↔ DvdFactorialSum q := by
  obtain ⟨m, rfl⟩ : ∃ m, n = m + 2 := ⟨n - 2, by omega⟩
  exact dvd_cofactor_iff' hq hdvd

/-! ## Valuations

`factorization_numDerangements` and `dvd_factorization_of_eq_pow`, with their proofs, follow
`factorization_inherited_from_index` and `power_exponent_dvd_inherited_factorization` in the
reduction `R1` (Heart-galaxy) of the Left to Solve proof tree.  There the condition on `p` is
written as `(-1)^(p-1) D(p-1) ≢ 1 (mod p)`, which is the same as `p ∤ 1! + ⋯ + (p-1)!`. -/

/-- If the prime `p` divides `n - 1` and does not divide `1! + ⋯ + (p-1)!`, then
`v_p(D(n)) = v_p(n - 1)`. -/
theorem factorization_numDerangements {p n : ℕ} (hp : p.Prime) (hn : 2 ≤ n) (hdvd : p ∣ n - 1)
    (hne : ¬ DvdFactorialSum p) :
    (numDerangements n).factorization p = (n - 1).factorization p := by
  have hC : ¬ p ∣ numDerangements (n - 2) + numDerangements (n - 1) := fun h =>
    hne ((dvd_cofactor_iff hp.pos hn hdvd).mp h)
  have hC0 : numDerangements (n - 2) + numDerangements (n - 1) ≠ 0 := fun h =>
    hC (h ▸ dvd_zero p)
  rw [numDerangements_eq_mul_cofactor hn, Nat.factorization_mul (by omega) hC0,
    Finsupp.add_apply, Nat.factorization_eq_zero_of_not_dvd hC, add_zero]

/-- The same statement with Mathlib's `padicValNat`. -/
theorem padicValNat_numDerangements {p n : ℕ} (hp : p.Prime) (hn : 2 ≤ n) (hdvd : p ∣ n - 1)
    (hne : ¬ DvdFactorialSum p) :
    padicValNat p (numDerangements n) = padicValNat p (n - 1) := by
  rw [← Nat.factorization_def _ hp, ← Nat.factorization_def _ hp]
  exact factorization_numDerangements hp hn hdvd hne

/-- If `D(n) = a ^ k`, the prime `p` divides `n - 1` and `p ∤ 1! + ⋯ + (p-1)!`, then
`k ∣ v_p(n - 1)`. -/
theorem dvd_factorization_of_eq_pow {p n a k : ℕ} (hp : p.Prime) (hn : 2 ≤ n)
    (hdvd : p ∣ n - 1) (hne : ¬ DvdFactorialSum p) (h : numDerangements n = a ^ k) :
    k ∣ (n - 1).factorization p := by
  rw [← factorization_numDerangements hp hn hdvd hne, h, Nat.factorization_pow]
  exact ⟨a.factorization p, rfl⟩

theorem dvd_padicValNat_of_eq_pow {p n a k : ℕ} (hp : p.Prime) (hn : 2 ≤ n)
    (hdvd : p ∣ n - 1) (hne : ¬ DvdFactorialSum p) (h : numDerangements n = a ^ k) :
    k ∣ padicValNat p (n - 1) := by
  rw [← Nat.factorization_def _ hp]
  exact dvd_factorization_of_eq_pow hp hn hdvd hne h

/-! ## The shape of `n - 1` in a solution of `D(n) = a ^ k` -/

/-- A positive integer all of whose prime exponents, except those of 3 and 11, are multiples
of `k` has the form `3 ^ r * 11 ^ s * b ^ k` with `r, s < k`. -/
theorem exists_pow_decomposition {M k : ℕ} (hM : M ≠ 0) (hk : 0 < k)
    (h : ∀ p : ℕ, p.Prime → p ≠ 3 → p ≠ 11 → k ∣ M.factorization p) :
    ∃ r s b : ℕ, r < k ∧ s < k ∧ M = 3 ^ r * 11 ^ s * b ^ k := by
  classical
  let f : ℕ →₀ ℕ := M.factorization.mapRange (fun e => e / k) (Nat.zero_div k)
  have hfapp : ∀ p, f p = M.factorization p / k := fun p => by
    simp only [f, Finsupp.mapRange_apply]
  have hfprime : ∀ p ∈ f.support, p.Prime := by
    intro p hp
    have hne : f p ≠ 0 := Finsupp.mem_support_iff.mp hp
    rw [hfapp] at hne
    have hpos : M.factorization p ≠ 0 := fun h0 => hne (by rw [h0, Nat.zero_div])
    by_contra hnp
    exact hpos (Nat.factorization_eq_zero_of_not_prime _ hnp)
  let b : ℕ := f.prod fun p e => p ^ e
  have hbfact : b.factorization = f := Nat.prod_pow_factorization_eq_self hfprime
  have hb0 : b ≠ 0 := by
    refine Finsupp.prod_ne_zero_iff.mpr fun p hp => ?_
    exact pow_ne_zero _ (hfprime p hp).ne_zero
  have h11 : Nat.Prime 11 := by norm_num
  have h3ne : (3 : ℕ) ^ (M.factorization 3 % k) ≠ 0 := pow_ne_zero _ (by norm_num)
  have h11ne : (11 : ℕ) ^ (M.factorization 11 % k) ≠ 0 := pow_ne_zero _ (by norm_num)
  refine ⟨M.factorization 3 % k, M.factorization 11 % k, b, Nat.mod_lt _ hk, Nat.mod_lt _ hk, ?_⟩
  apply Nat.eq_of_factorization_eq hM (mul_ne_zero (mul_ne_zero h3ne h11ne) (pow_ne_zero _ hb0))
  intro p
  rw [Nat.factorization_mul (mul_ne_zero h3ne h11ne) (pow_ne_zero _ hb0),
    Nat.factorization_mul h3ne h11ne, Finsupp.add_apply, Finsupp.add_apply,
    Nat.prime_three.factorization_pow, h11.factorization_pow, Nat.factorization_pow,
    Finsupp.smul_apply, smul_eq_mul, hbfact, hfapp, Finsupp.single_apply, Finsupp.single_apply]
  by_cases hp3 : p = 3
  · subst hp3
    have hd := Nat.mod_add_div (M.factorization 3) k
    simp only [if_true, show ¬ ((11 : ℕ) = 3) by norm_num, if_false, add_zero]
    exact hd.symm
  by_cases hp11 : p = 11
  · subst hp11
    have hd := Nat.mod_add_div (M.factorization 11) k
    simp only [if_true, show ¬ ((3 : ℕ) = 11) by norm_num, if_false, zero_add]
    exact hd.symm
  have hp3' : ¬ (3 = p) := fun h => hp3 h.symm
  have hp11' : ¬ (11 = p) := fun h => hp11 h.symm
  simp only [hp3', hp11', if_false, zero_add]
  by_cases hpp : p.Prime
  · exact (Nat.mul_div_cancel' (h p hpp hp3 hp11)).symm
  · rw [Nat.factorization_eq_zero_of_not_prime _ hpp, Nat.zero_div, mul_zero]

/-- **Dichotomy.**  If `D(n) = a ^ k` with `n ≥ 2` and `k ≥ 1`, then either `n - 1` is
divisible by a prime `p` other than 3 and 11 with `p ∣ 1! + ⋯ + (p-1)!`, or
`n = 3 ^ r * 11 ^ s * b ^ k + 1` with `r, s < k`. -/
theorem eq_pow_dichotomy {n a k : ℕ} (hn : 2 ≤ n) (hk : 0 < k)
    (h : numDerangements n = a ^ k) :
    (∃ p : ℕ, p.Prime ∧ p ≠ 3 ∧ p ≠ 11 ∧ p ∣ n - 1 ∧ DvdFactorialSum p) ∨
      ∃ r s b : ℕ, r < k ∧ s < k ∧ n = 3 ^ r * 11 ^ s * b ^ k + 1 := by
  by_cases hex : ∃ p : ℕ, p.Prime ∧ p ≠ 3 ∧ p ≠ 11 ∧ p ∣ n - 1 ∧ DvdFactorialSum p
  · exact Or.inl hex
  · right
    have hdiv : ∀ p : ℕ, p.Prime → p ≠ 3 → p ≠ 11 → k ∣ (n - 1).factorization p := by
      intro p hp h3 h11
      by_cases hpd : p ∣ n - 1
      · exact dvd_factorization_of_eq_pow hp hn hpd
          (fun hF => hex ⟨p, hp, h3, h11, hpd, hF⟩) h
      · rw [Nat.factorization_eq_zero_of_not_dvd hpd]
        exact dvd_zero k
    obtain ⟨r, s, b, hr, hs, hM⟩ := exists_pow_decomposition (by omega : n - 1 ≠ 0) hk hdiv
    exact ⟨r, s, b, hr, hs, by omega⟩

/-! ## Exponents `k` with `n < 2 ^ k` -/

theorem dvdFactorialSum_three : DvdFactorialSum 3 := by decide

theorem dvdFactorialSum_nine : DvdFactorialSum 9 := by decide

theorem not_dvdFactorialSum_twentySeven : ¬ DvdFactorialSum 27 := by decide

theorem dvdFactorialSum_eleven : DvdFactorialSum 11 := by decide

set_option maxRecDepth 100000 in
theorem not_dvdFactorialSum_oneHundredTwentyOne : ¬ DvdFactorialSum 121 := by decide

/-- If `p ^ t` divides `1! + ⋯ + (p^t - 1)!`, `p ^ (t+1)` does not divide
`1! + ⋯ + (p^(t+1) - 1)!`, and `p ^ (t+1) ∣ n - 1`, then `v_p(D(n)) = v_p(n - 1) + t`. -/
theorem factorization_numDerangements_of_level {p t n : ℕ} (hp : p.Prime) (hn : 2 ≤ n)
    (hdvd : p ^ (t + 1) ∣ n - 1) (hlo : DvdFactorialSum (p ^ t))
    (hhi : ¬ DvdFactorialSum (p ^ (t + 1))) :
    (numDerangements n).factorization p = (n - 1).factorization p + t := by
  have hloDvd : p ^ t ∣ numDerangements (n - 2) + numDerangements (n - 1) :=
    (dvd_cofactor_iff (pow_pos hp.pos _) hn
      ((pow_dvd_pow p (by omega : t ≤ t + 1)).trans hdvd)).mpr hlo
  have hhiNDvd : ¬ p ^ (t + 1) ∣ numDerangements (n - 2) + numDerangements (n - 1) := fun h =>
    hhi ((dvd_cofactor_iff (pow_pos hp.pos _) hn hdvd).mp h)
  have hC0 : numDerangements (n - 2) + numDerangements (n - 1) ≠ 0 := fun h =>
    hhiNDvd (h ▸ dvd_zero _)
  have hloVal := (hp.pow_dvd_iff_le_factorization hC0).mp hloDvd
  have hhiVal : ¬ t + 1 ≤ (numDerangements (n - 2) + numDerangements (n - 1)).factorization p :=
    fun h => hhiNDvd ((hp.pow_dvd_iff_le_factorization hC0).mpr h)
  rw [numDerangements_eq_mul_cofactor hn, Nat.factorization_mul (by omega) hC0,
    Finsupp.add_apply]
  omega

/-- If `27 ∣ n - 1`, then `v_3(D(n)) = v_3(n - 1) + 2`. -/
theorem factorization_three {n : ℕ} (hn : 2 ≤ n) (hdvd : 27 ∣ n - 1) :
    (numDerangements n).factorization 3 = (n - 1).factorization 3 + 2 :=
  factorization_numDerangements_of_level (p := 3) (t := 2) Nat.prime_three hn hdvd
    dvdFactorialSum_nine not_dvdFactorialSum_twentySeven

/-- If `121 ∣ n - 1`, then `v_11(D(n)) = v_11(n - 1) + 1`. -/
theorem factorization_eleven {n : ℕ} (hn : 2 ≤ n) (hdvd : 121 ∣ n - 1) :
    (numDerangements n).factorization 11 = (n - 1).factorization 11 + 1 :=
  factorization_numDerangements_of_level (p := 11) (t := 1) (by norm_num) hn hdvd
    dvdFactorialSum_eleven not_dvdFactorialSum_oneHundredTwentyOne

theorem two_pow_le_three_pow {k r : ℕ} (hk : 6 ≤ k) (hr : k ≤ r + 2) : 2 ^ k ≤ 3 ^ r := by
  obtain ⟨t, rfl⟩ := Nat.exists_eq_add_of_le hk
  calc
    2 ^ (6 + t) = 2 ^ 6 * 2 ^ t := pow_add _ _ _
    _ ≤ 3 ^ 4 * 3 ^ t := Nat.mul_le_mul (by decide)
      (Nat.pow_le_pow_left (by decide : (2 : ℕ) ≤ 3) t)
    _ = 3 ^ (4 + t) := (pow_add _ _ _).symm
    _ ≤ 3 ^ r := Nat.pow_le_pow_right (by decide : 0 < 3) (by omega)

/-- If `n - 1` has no prime factor other than 3 and 11 and `100 < n < 2 ^ k`, then `D(n)` is
not a `k`-th power. -/
theorem not_pow_of_three_eleven_support {n a k : ℕ} (hn : 100 < n) (hlt : n < 2 ^ k)
    (hs : ∀ p : ℕ, p.Prime → p ∣ n - 1 → p = 3 ∨ p = 11) : numDerangements n ≠ a ^ k := by
  intro eq
  have hM : n - 1 ≠ 0 := by omega
  have h11 : Nat.Prime 11 := by norm_num
  have hk : 6 ≤ k := by
    by_contra hk6
    have hb : 2 ^ k ≤ (2 : ℕ) ^ 6 := Nat.pow_le_pow_right (by decide) (by omega)
    norm_num at hb
    omega
  -- `n - 1 = 3 ^ r * 11 ^ s`
  have hshape : n - 1 = 3 ^ (n - 1).factorization 3 * 11 ^ (n - 1).factorization 11 := by
    apply Nat.eq_of_factorization_eq hM (by positivity)
    intro p
    rw [Nat.factorization_mul (by positivity) (by positivity), Finsupp.add_apply,
      Nat.prime_three.factorization_pow, h11.factorization_pow]
    by_cases hp3 : p = 3
    · subst hp3
      simp
    by_cases hp11 : p = 11
    · subst hp11
      simp
    have hz : (n - 1).factorization p = 0 := by
      by_cases hpp : p.Prime
      · exact Nat.factorization_eq_zero_of_not_dvd fun hd => (hs p hpp hd).elim hp3 hp11
      · exact Nat.factorization_eq_zero_of_not_prime _ hpp
    simp [hz, hp3, hp11]
  -- the two valuations of `D(n) = a ^ k` are multiples of `k`
  have hval : ∀ p : ℕ, k ∣ (numDerangements n).factorization p := fun p => by
    rw [eq, Nat.factorization_pow]
    exact ⟨a.factorization p, rfl⟩
  set r := (n - 1).factorization 3 with hr
  set s := (n - 1).factorization 11 with hsdef
  have h3pos : 0 < 3 ^ r := by positivity
  have h11pos : 0 < 11 ^ s := by positivity
  by_cases hr3 : 3 ≤ r
  · have hd27 : 27 ∣ n - 1 := by
      rw [hshape]
      exact (pow_dvd_pow 3 hr3).trans (dvd_mul_right _ _)
    have hkd : k ∣ r + 2 := by
      have h := hval 3
      rwa [factorization_three (by omega) hd27] at h
    have hle : k ≤ r + 2 := Nat.le_of_dvd (by omega) hkd
    have h2 : 2 ^ k ≤ 3 ^ r := two_pow_le_three_pow hk hle
    have h3 : 3 ^ r ≤ 3 ^ r * 11 ^ s := Nat.le_mul_of_pos_right _ h11pos
    omega
  · have hs2 : 2 ≤ s := by
      by_contra hs2
      have h1 : 3 ^ r ≤ 3 ^ 2 := Nat.pow_le_pow_right (by decide) (by omega)
      have h2 : 11 ^ s ≤ 11 ^ 1 := Nat.pow_le_pow_right (by decide) (by omega)
      have hmul : 3 ^ r * 11 ^ s ≤ 3 ^ 2 * 11 ^ 1 := Nat.mul_le_mul h1 h2
      norm_num at hmul
      omega
    have hd121 : 121 ∣ n - 1 := by
      rw [hshape]
      exact (pow_dvd_pow 11 hs2).trans (dvd_mul_left _ _)
    have hkd : k ∣ s + 1 := by
      have h := hval 11
      rwa [factorization_eleven (by omega) hd121] at h
    have hle : k ≤ s + 1 := Nat.le_of_dvd (by omega) hkd
    have h2 : 2 ^ k ≤ 3 ^ s := two_pow_le_three_pow hk (by omega)
    have h3 : 3 ^ s ≤ 11 ^ s := Nat.pow_le_pow_left (by decide) s
    have h4 : 11 ^ s ≤ 3 ^ r * 11 ^ s := Nat.le_mul_of_pos_left _ h3pos
    omega

/-- **Large exponents.**  If `D(n) = a ^ k` with `100 < n < 2 ^ k`, then `n - 1` is divisible
by a prime `p` other than 3 and 11 with `p ∣ 1! + ⋯ + (p-1)!`. -/
theorem large_exponent {n a k : ℕ} (hn : 100 < n) (hlt : n < 2 ^ k)
    (h : numDerangements n = a ^ k) :
    ∃ p : ℕ, p.Prime ∧ p ≠ 3 ∧ p ≠ 11 ∧ p ∣ n - 1 ∧ DvdFactorialSum p := by
  by_contra hex
  refine not_pow_of_three_eleven_support hn hlt ?_ h
  intro p hp hpd
  by_contra hne
  have h3 : p ≠ 3 := fun h3 => hne (Or.inl h3)
  have h11 : p ≠ 11 := fun h11 => hne (Or.inr h11)
  have hM : n - 1 ≠ 0 := by omega
  have hF : ¬ DvdFactorialSum p := fun hF => hex ⟨p, hp, h3, h11, hpd, hF⟩
  have hval := dvd_factorization_of_eq_pow hp (by omega) hpd hF h
  have hk := Nat.le_of_dvd (hp.factorization_pos_of_dvd hM hpd) hval
  have hpd' : p ^ k ∣ n - 1 := (hp.pow_dvd_iff_le_factorization hM).mpr hk
  have hbound := (Nat.pow_le_pow_left hp.two_le k).trans (Nat.le_of_dvd (by omega) hpd')
  omega

/-! ## The same statements relative to a table of the primes `p ∣ 1! + ⋯ + (p-1)!`

`TableUpTo B` says that 3 and 11 are the only primes `p ≤ B` dividing `1! + ⋯ + (p-1)!`.
It is a hypothesis in this section.  The file proves it for `B = 2 ^ 20`
(`tableUpTo_two_pow_twenty` below); for `B = 2 ^ 40` it is not proved here. -/

/-- 3 and 11 are the only primes `p ≤ B` that divide `1! + 2! + ⋯ + (p-1)!`. -/
def TableUpTo (B : ℕ) : Prop :=
  ∀ p : ℕ, p.Prime → p ≤ B → DvdFactorialSum p → p = 3 ∨ p = 11

/-- A small instance, checked by the kernel, as a test of the definition. -/
theorem tableUpTo_sixty : TableUpTo 60 := by
  intro p hp hle
  have hlt : p < 61 := by omega
  revert hp
  revert p
  decide

theorem eq_pow_reduction {B n a k : ℕ} (hB : TableUpTo B) (hn : 2 ≤ n) (hk : 0 < k)
    (h : numDerangements n = a ^ k) :
    (∃ p : ℕ, p.Prime ∧ B < p ∧ p ∣ n - 1 ∧ DvdFactorialSum p) ∨
      ∃ r s b : ℕ, r < k ∧ s < k ∧ n = 3 ^ r * 11 ^ s * b ^ k + 1 := by
  rcases eq_pow_dichotomy hn hk h with ⟨p, hp, h3, h11, hpd, hF⟩ | hshape
  · left
    refine ⟨p, hp, ?_, hpd, hF⟩
    by_contra hle
    exact (hB p hp (by omega) hF).elim h3 h11
  · exact Or.inr hshape

theorem large_exponent_reduction {B n a k : ℕ} (hB : TableUpTo B) (hn : 100 < n)
    (hlt : n < 2 ^ k) (h : numDerangements n = a ^ k) :
    ∃ p : ℕ, p.Prime ∧ B < p ∧ p ∣ n - 1 ∧ DvdFactorialSum p := by
  obtain ⟨p, hp, h3, h11, hpd, hF⟩ := large_exponent hn hlt h
  refine ⟨p, hp, ?_, hpd, hF⟩
  by_contra hle
  exact (hB p hp (by omega) hF).elim h3 h11

/-- Under the table hypothesis no index `n` with `100 < n ≤ B + 1` and `n < 2 ^ k` gives a
`k`-th power. -/
theorem not_pow_of_le_table_bound {B n a k : ℕ} (hB : TableUpTo B) (hn : 100 < n)
    (hnB : n ≤ B + 1) (hlt : n < 2 ^ k) : numDerangements n ≠ a ^ k := by
  intro h
  obtain ⟨p, _, hBp, hpd, _⟩ := large_exponent_reduction hB hn hlt h
  have := Nat.le_of_dvd (by omega) hpd
  omega

/-! ## Squares

A square `D(n)` with `n > 4` forces `n = 3 * v ^ 2 + 1` with `v ≡ ±1 (mod 6)`, unless `n - 1`
is divisible by a prime `p ∉ {3, 11}` with `p ∣ 1! + ⋯ + (p-1)!`.  The proof uses the residues
of `D(n)` modulo `n`, `n - 2`, `n - 3` and `n - 5`, which are `±D(0)`, `±D(2)`, `±D(3)`, `±D(5)`.
These arguments are taken from the Left to Solve proof tree of this problem: the residues
modulo `n`, `n - 2` and `n - 3` are used in its reduction `R1` (Heart-galaxy); the condition
modulo `n - 5` is stated in its reduction `R1.H2.R1` (davidNbreslauer) and proved in the proof
of the step `R1.H2.R1.H1` (Zauberio).  The proofs below are written again from Mathlib
alone. -/

/-- `D(n) ≡ (-1)^n S(n)` modulo `d`. -/
theorem cast_numDerangements (d n : ℕ) :
    (numDerangements n : ZMod d) = (-1) ^ n * signedMod d n := by
  simp only [signedMod, signedD_eq, Int.cast_mul, Int.cast_pow, Int.cast_neg, Int.cast_one,
    Int.cast_natCast]
  rcases neg_one_pow_eq_or (R := ZMod d) n with h | h <;> simp [h]

/-- If `d ∣ n - r` with `r ≤ n`, then `S(n) ≡ S(r)` modulo `d`. -/
theorem signedMod_eq_of_dvd_sub {d n r : ℕ} (hd : 0 < d) (hr : r ≤ n) (hdvd : d ∣ n - r) :
    signedMod d n = signedMod d r := by
  obtain ⟨t, ht⟩ := hdvd
  have hn : n = r + d * t := by omega
  rw [hn]
  exact signedMod_add_mul hd r t

theorem signedD_two : signedD 2 = 1 := by decide

theorem signedD_three : signedD 3 = -2 := by decide

theorem signedD_five : signedD 5 = -44 := by decide

/-- If `D(n)` is a square, `d ∣ n - r` and `r ≤ n`, then `(-1)^n S(r)` is a square modulo `d`. -/
theorem isSquare_offset {n a d r : ℕ} (h : numDerangements n = a ^ 2) (hd : 0 < d)
    (hr : r ≤ n) (hdvd : d ∣ n - r) :
    IsSquare ((((-1 : ℤ) ^ n * signedD r : ℤ)) : ZMod d) := by
  refine ⟨(a : ZMod d), ?_⟩
  have hc := cast_numDerangements d n
  rw [h, signedMod_eq_of_dvd_sub hd hr hdvd] at hc
  push_cast at hc ⊢
  rw [signedMod] at hc
  rw [← hc]
  ring

theorem not_isSquare_neg_one {m : ℕ} (hm : m % 4 = 3) : ¬ IsSquare (((-1 : ℤ)) : ZMod m) := by
  have hodd : Odd m := Nat.odd_iff.mpr (by omega)
  have hJ : jacobiSym (-1) m = -1 := by
    rw [jacobiSym.at_neg_one hodd, ZMod.χ₄_nat_eq_if_mod_four]
    simp [hm, Nat.odd_iff.mp hodd]
  exact ZMod.nonsquare_of_jacobiSym_eq_neg_one hJ

/-- For odd `n > 2` the number `D(n)` is not a square: it is `-1` modulo `n` and modulo `n - 2`,
and one of these two numbers is 3 modulo 4. -/
theorem not_sq_of_odd {n a : ℕ} (hn : 2 < n) (hodd : Odd n) : numDerangements n ≠ a ^ 2 := by
  intro h
  have h4 : n % 4 = 1 ∨ n % 4 = 3 := by have := Nat.odd_iff.mp hodd; omega
  rcases h4 with h4 | h4
  · have hs := isSquare_offset (d := n - 2) (r := 2) h (by omega) (by omega) (dvd_refl _)
    rw [hodd.neg_one_pow, signedD_two, mul_one] at hs
    exact not_isSquare_neg_one (m := n - 2) (by omega) hs
  · have hs := isSquare_offset (d := n) (r := 0) h (by omega) (by omega) (by simp)
    rw [hodd.neg_one_pow, show signedD 0 = 1 from rfl, mul_one] at hs
    exact not_isSquare_neg_one h4 hs

/-- If `D(n)` is a square and `n > 2` is even, then `n` is 4 or 6 modulo 8: `D(n) ≡ -2` modulo
`n - 3`. -/
theorem mod_eight_of_sq {n a : ℕ} (hn : 2 < n) (he : Even n) (h : numDerangements n = a ^ 2) :
    n % 8 = 4 ∨ n % 8 = 6 := by
  have hn2 := Nat.even_iff.mp he
  have hodd : Odd (n - 3) := Nat.odd_iff.mpr (by omega)
  have hs := isSquare_offset (d := n - 3) (r := 3) h (by omega) (by omega) (dvd_refl _)
  rw [he.neg_one_pow, signedD_three, one_mul] at hs
  by_contra hcon
  have h8 : (n - 3) % 8 = 5 ∨ (n - 3) % 8 = 7 := by omega
  have hJ : jacobiSym (-2) (n - 3) = -1 := by
    rw [jacobiSym.at_neg_two hodd, ZMod.χ₈'_nat_eq_if_mod_eight]
    rcases h8 with h8 | h8 <;> simp [h8, Nat.odd_iff.mp hodd]
  exact ZMod.nonsquare_of_jacobiSym_eq_neg_one hJ hs

theorem jacobiSym_neg_forty_four {d : ℕ} (hd : Odd d) :
    jacobiSym (-44 : ℤ) d = jacobiSym (d : ℤ) 11 := by
  have h44 : (-44 : ℤ) = 2 ^ 2 * (-1 * (11 : ℕ)) := by norm_num
  have hcop2 : (2 : ℤ).gcd d = 1 := by
    simpa [Int.gcd] using Nat.coprime_two_left.mpr hd
  rw [h44, jacobiSym.mul_left, jacobiSym.sq_one' hcop2, one_mul,
    jacobiSym.mul_left, jacobiSym.at_neg_one hd]
  have hd4 : d % 4 = 1 ∨ d % 4 = 3 := by have := Nat.odd_iff.mp hd; omega
  rcases hd4 with h4 | h4
  · have hchi : ZMod.χ₄ d = 1 := by
      rw [ZMod.χ₄_nat_eq_if_mod_four]; simp [h4, Nat.odd_iff.mp hd]
    rw [hchi, one_mul, jacobiSym.quadratic_reciprocity_one_mod_four' (by decide : Odd 11) h4]
  · have hchi : ZMod.χ₄ d = -1 := by
      rw [ZMod.χ₄_nat_eq_if_mod_four]; simp [h4, Nat.odd_iff.mp hd]
    rw [hchi, jacobiSym.quadratic_reciprocity_three_mod_four (by decide : 11 % 4 = 3) h4]
    ring

theorem jacobiSym_seven_eleven : jacobiSym ((7 : ℕ) : ℤ) 11 = -1 := by
  rw [jacobiSym.quadratic_reciprocity_three_mod_four (by decide : 7 % 4 = 3)
    (by decide : 11 % 4 = 3), jacobiSym.mod_left]
  have h11 : ((11 : ℕ) : ℤ) % (7 : ℕ) = (2 : ℤ) ^ 2 := by norm_num
  rw [h11, jacobiSym.sq_one' (by decide)]

/-- If `D(n)` is a square and `n ≥ 5` is even, then 11 does not divide `n - 1`: `D(n) ≡ -44`
modulo `n - 5`, so `n - 5` is a square modulo 11, and 7 is not. -/
theorem eleven_not_dvd_of_sq {n a : ℕ} (hn : 5 ≤ n) (he : Even n)
    (h : numDerangements n = a ^ 2) : ¬ 11 ∣ n - 1 := by
  intro h11
  have hn2 := Nat.even_iff.mp he
  have hodd : Odd (n - 5) := Nat.odd_iff.mpr (by omega)
  have hs := isSquare_offset (d := n - 5) (r := 5) h (by omega) (by omega) (dvd_refl _)
  rw [he.neg_one_pow, signedD_five, one_mul] at hs
  have hmod : (n - 5) % 11 = 7 := by
    obtain ⟨t, ht⟩ := h11
    omega
  have hJ : jacobiSym (-44) (n - 5) = -1 := by
    rw [jacobiSym_neg_forty_four hodd, jacobiSym.mod_left]
    have hcast : ((n - 5 : ℕ) : ℤ) % ((11 : ℕ) : ℤ) = ((7 : ℕ) : ℤ) := by
      exact_mod_cast hmod
    rw [hcast]
    exact jacobiSym_seven_eleven
  exact ZMod.nonsquare_of_jacobiSym_eq_neg_one hJ hs

/-- **Shape of a square.**  If `D(n)` is a square and `n > 4`, then `n - 1` is divisible by a
prime `p` other than 3 and 11 with `p ∣ 1! + ⋯ + (p-1)!`, or `n = 3 * v ^ 2 + 1` with
`v ≡ ±1 (mod 6)`. -/
theorem square_shape {n a : ℕ} (hn : 4 < n) (h : numDerangements n = a ^ 2) :
    (∃ p : ℕ, p.Prime ∧ p ≠ 3 ∧ p ≠ 11 ∧ p ∣ n - 1 ∧ DvdFactorialSum p) ∨
      ∃ v : ℕ, (v % 6 = 1 ∨ v % 6 = 5) ∧ n = 3 * v ^ 2 + 1 := by
  have he : Even n := by
    rcases Nat.even_or_odd n with he | ho
    · exact he
    · exact absurd h (not_sq_of_odd (by omega) ho)
  have hn2 := Nat.even_iff.mp he
  have h8 := mod_eight_of_sq (by omega) he h
  have h11 := eleven_not_dvd_of_sq (by omega) he h
  rcases eq_pow_dichotomy (by omega) (by norm_num : 0 < 2) h with hp | ⟨r, s, b, hr, hs, hnb⟩
  · exact Or.inl hp
  right
  have hs0 : s = 0 := by
    by_contra hs0
    have hs1 : s = 1 := by omega
    apply h11
    rw [hnb, hs1, Nat.add_sub_cancel]
    exact Dvd.intro_left (3 ^ r) (by ring) |>.mul_right (b ^ 2)
  subst hs0
  have hb8 : b ^ 2 % 8 = 0 ∨ b ^ 2 % 8 = 1 ∨ b ^ 2 % 8 = 4 := by
    rw [Nat.pow_mod]
    have hb := Nat.mod_lt b (by decide : 0 < 8)
    interval_cases (b % 8) <;> decide
  have hr1 : r = 1 := by
    by_contra hr1
    have hr0 : r = 0 := by omega
    rw [hr0] at hnb
    norm_num at hnb
    omega
  subst hr1
  have hnb' : n = 3 * b ^ 2 + 1 := by rw [hnb]; ring
  refine ⟨b, ?_, hnb'⟩
  have hb2 : b % 2 = 1 := by
    by_contra hb2
    have hb0 : b % 2 = 0 := by omega
    obtain ⟨c, hc⟩ := Nat.dvd_of_mod_eq_zero hb0
    have : b ^ 2 = 2 * (2 * c ^ 2) := by rw [hc]; ring
    omega
  have hb3 : ¬ 3 ∣ b := by
    intro hb3
    obtain ⟨c, hc⟩ := hb3
    have hb0 : b ≠ 0 := by
      rintro rfl
      norm_num at hnb'
      omega
    have h27 : 27 ∣ n - 1 := by
      rw [hnb', Nat.add_sub_cancel, hc]
      exact ⟨c ^ 2, by ring⟩
    have hval := factorization_three (by omega : 2 ≤ n) h27
    have hleft : (numDerangements n).factorization 3 = 2 * a.factorization 3 := by
      rw [h, Nat.factorization_pow]
      rfl
    have hright : (n - 1).factorization 3 = 1 + 2 * b.factorization 3 := by
      rw [hnb', Nat.add_sub_cancel, Nat.factorization_mul (by norm_num) (pow_ne_zero _ hb0),
        Nat.factorization_pow, Finsupp.add_apply, Nat.prime_three.factorization_self]
      rfl
    omega
  omega

/-! ### Assembly for squares

`SquareSearch V` says that no `v ≡ ±1 (mod 6)` with `1 < v ≤ V` makes `D(3 v ^ 2 + 1)` a
square.  It is a hypothesis in this section.  `squareSearch_lean` below proves it for
`V = 640000000000`; the program `square_family/k3_bitsieve.c` tests it for `V = 10 ^ 14`. -/

/-- For `1 < v ≤ V` with `v ≡ ±1 (mod 6)` the number `D(3 * v ^ 2 + 1)` is not a square. -/
def SquareSearch (V : ℕ) : Prop :=
  ∀ v a : ℕ, 1 < v → v ≤ V → (v % 6 = 1 ∨ v % 6 = 5) → numDerangements (3 * v ^ 2 + 1) ≠ a ^ 2

/-- Assume the table up to `B` and the square search up to `V`.  If `4 < n ≤ 3 * V ^ 2 + 1` and
`D(n)` is a square, then `n - 1` is divisible by a prime `p > B` with `p ∣ 1! + ⋯ + (p-1)!`. -/
theorem square_requires_large_prime {B V n a : ℕ} (hB : TableUpTo B) (hV : SquareSearch V)
    (hn : 4 < n) (hnV : n ≤ 3 * V ^ 2 + 1) (h : numDerangements n = a ^ 2) :
    ∃ p : ℕ, p.Prime ∧ B < p ∧ p ∣ n - 1 ∧ DvdFactorialSum p := by
  rcases square_shape hn h with ⟨p, hp, h3, h11, hpd, hF⟩ | ⟨v, hv6, hnv⟩
  · refine ⟨p, hp, ?_, hpd, hF⟩
    by_contra hle
    exact (hB p hp (by omega) hF).elim h3 h11
  · exfalso
    subst hnv
    have hv1 : 1 < v := by
      by_contra hv1
      have hv' : v = 1 := by omega
      rw [hv'] at hn
      norm_num at hn
    have hvV : v ≤ V := by
      by_contra hvV
      have h1 : V + 1 ≤ v := by omega
      have h2 : (V + 1) ^ 2 ≤ v ^ 2 := Nat.pow_le_pow_left h1 2
      nlinarith
    exact hV v a hv1 hvV hv6 h

/-! ## The table up to `2 ^ 20`, checked by Lean itself

Let `N = 2 ^ e`.  A prime `p ≤ N` with `p ∣ 1! + ⋯ + (p-1)!` divides `N!`, and it divides
`1! + ⋯ + (N-1)!`, because `j!` is divisible by `p` for `j ≥ p`.  So `p` divides the greatest
common divisor of these two numbers.  For `N = 2 ^ 20` the Lean kernel computes both numbers
(5.9 million decimal digits each) by a product tree and finds the greatest common divisor
`99 = 3 ^ 2 * 11`.  So `p` is 3 or 11.

The same certificate, with `N = 2 ^ 18`, is used in the public repository of the Left to Solve
project, in the proof of step `R1.H3.R4.H3.R2.H1` of this problem (survexman, 24 Dec 2026). -/

/-- `factorialBlock n e` is the pair
`((n+1)(n+2)⋯(n+2^e), ∑_{j < 2^e} (n+1)(n+2)⋯(n+j))`, computed from the two halves of the
block of `2 ^ e` consecutive numbers after `n`. -/
def factorialBlock (n : ℕ) : ℕ → ℕ × ℕ
  | 0 => (n + 1, 1)
  | e + 1 =>
    let left := factorialBlock n e
    let right := factorialBlock (n + 2 ^ e) e
    (left.1 * right.1, left.2 + left.1 * right.2)

theorem factorialBlock_eq (e n : ℕ) :
    factorialBlock n e =
      ((n + 1).ascFactorial (2 ^ e), ∑ j ∈ Finset.range (2 ^ e), (n + 1).ascFactorial j) := by
  induction e generalizing n with
  | zero => simp [factorialBlock, Nat.ascFactorial]
  | succ e ih =>
    have hlen : 2 ^ (e + 1) = 2 ^ e + 2 ^ e := by rw [pow_succ, Nat.mul_two]
    have hprod (j : ℕ) :
        (n + 1).ascFactorial (2 ^ e) * (n + 2 ^ e + 1).ascFactorial j =
          (n + 1).ascFactorial (2 ^ e + j) := by
      rw [show n + 2 ^ e + 1 = n + 1 + 2 ^ e by omega, Nat.ascFactorial_mul_ascFactorial]
    rw [factorialBlock, ih n, ih (n + 2 ^ e)]
    rw [hlen, Finset.sum_range_add, Finset.mul_sum]
    simp_rw [hprod]

/-- For `n = 0` the pair is `((2^e)!, 0! + 1! + ⋯ + (2^e - 1)!)`. -/
theorem factorialBlock_zero (e : ℕ) :
    factorialBlock 0 e = ((2 ^ e).factorial, ∑ j ∈ Finset.range (2 ^ e), j.factorial) := by
  rw [factorialBlock_eq, Nat.zero_add]
  simp only [Nat.one_ascFactorial]

/-- A prime `p ≤ 2 ^ e` with `p ∣ 1! + ⋯ + (p-1)!` divides
`gcd((2^e)!, 1! + ⋯ + (2^e - 1)!)`. -/
theorem dvd_block_gcd {p e : ℕ} (hp : p.Prime) (hle : p ≤ 2 ^ e) (hF : DvdFactorialSum p) :
    p ∣ (factorialBlock 0 e).1.gcd ((factorialBlock 0 e).2 - 1) := by
  rw [factorialBlock_zero]
  refine Nat.dvd_gcd (Nat.dvd_factorial hp.pos hle) ?_
  have hsplit : ∑ j ∈ Finset.range (2 ^ e), j.factorial =
      1 + ∑ j ∈ Finset.Ico 1 (2 ^ e), j.factorial := by
    rw [Finset.range_eq_Ico, Finset.sum_eq_sum_Ico_succ_bot (by positivity)]
    simp
  have hcons : ∑ j ∈ Finset.Ico 1 (2 ^ e), j.factorial =
      ∑ j ∈ Finset.Ico 1 p, j.factorial + ∑ j ∈ Finset.Ico p (2 ^ e), j.factorial :=
    (Finset.sum_Ico_consecutive _ hp.one_lt.le hle).symm
  have htail : p ∣ ∑ j ∈ Finset.Ico p (2 ^ e), j.factorial :=
    Finset.dvd_sum fun j hj => Nat.dvd_factorial hp.pos (Finset.mem_Ico.mp hj).1
  rw [hsplit, Nat.add_sub_cancel_left, hcons]
  exact Nat.dvd_add hF htail

/-- If the greatest common divisor is 99, the table holds up to `2 ^ e`. -/
theorem tableUpTo_of_block_gcd {e : ℕ}
    (h : (factorialBlock 0 e).1.gcd ((factorialBlock 0 e).2 - 1) = 99) : TableUpTo (2 ^ e) := by
  intro p hp hle hF
  have hdvd := dvd_block_gcd hp hle hF
  rw [h] at hdvd
  rcases hp.dvd_mul.mp (show p ∣ 3 ^ 2 * 11 from hdvd) with h3 | h11
  · exact Or.inl ((Nat.prime_dvd_prime_iff_eq hp Nat.prime_three).mp (hp.dvd_of_dvd_pow h3))
  · exact Or.inr ((Nat.prime_dvd_prime_iff_eq hp (by norm_num)).mp h11)

/-- The pair `factorialBlock n 4` for the sixteen numbers `n + 1, …, n + 16`, written out, so
that the kernel evaluates it by plain arithmetic. -/
def leafBlock (n : ℕ) : ℕ × ℕ :=
  ((n + 1) * (n + 2) * (n + 3) * (n + 4) * (n + 5) * (n + 6) * (n + 7) * (n + 8) * (n + 9) *
      (n + 10) * (n + 11) * (n + 12) * (n + 13) * (n + 14) * (n + 15) * (n + 16),
    1 + (n + 1) * (1 + (n + 2) * (1 + (n + 3) * (1 + (n + 4) * (1 + (n + 5) * (1 + (n + 6) *
      (1 + (n + 7) * (1 + (n + 8) * (1 + (n + 9) * (1 + (n + 10) * (1 + (n + 11) * (1 + (n + 12) *
      (1 + (n + 13) * (1 + (n + 14) * (1 + (n + 15))))))))))))))))

theorem leafBlock_eq (n : ℕ) : leafBlock n = factorialBlock n 4 := by
  simp only [leafBlock, factorialBlock, Prod.mk.injEq]
  constructor <;> ring

/-- The pair `factorialBlock n (e + 4)`, computed with leaves of sixteen numbers. -/
def fastBlock (n : ℕ) : ℕ → ℕ × ℕ
  | 0 => leafBlock n
  | e + 1 =>
    let left := fastBlock n e
    let right := fastBlock (n + 2 ^ (e + 4)) e
    (left.1 * right.1, left.2 + left.1 * right.2)

theorem fastBlock_eq (e n : ℕ) : fastBlock n e = factorialBlock n (e + 4) := by
  induction e generalizing n with
  | zero => exact leafBlock_eq n
  | succ e ih => simp only [fastBlock, factorialBlock, ih]

/-- The kernel computation: `gcd((2^20)!, 1! + 2! + ⋯ + (2^20 - 1)!) = 99`. -/
theorem block_gcd_twenty : (fastBlock 0 16).1.gcd ((fastBlock 0 16).2 - 1) = 99 := by
  decide +kernel

/-- 3 and 11 are the only primes `p ≤ 2 ^ 20 = 1048576` with `p ∣ 1! + ⋯ + (p-1)!`. -/
theorem tableUpTo_two_pow_twenty : TableUpTo (2 ^ 20) := by
  have h := block_gcd_twenty
  rw [fastBlock_eq] at h
  have hT : TableUpTo (2 ^ (16 + 4)) := tableUpTo_of_block_gcd h
  exact hT

/-! ## Searches checked by Lean itself

The residue of `D(n)` modulo a prime `q` is computed from `n mod q` by the recurrence of `S`.
If this residue is not zero and its `(q-1)/k`-th power is not 1 modulo `q`, then `D(n)` is not
a `k`-th power.  The functions below are evaluated by the Lean kernel (`decide +kernel`); no
external program enters.

Searches of this kind, checked by the Lean kernel, exist already in the Left to Solve proof
tree of this problem: the proof of its step `R1.H1` (all `n ≤ 10000`, with certificates of the
kind used in `small_range` below), the reduction `R1.H2.R1.H3.R2` by ryouiki (the squares
`n = 3 v ^ 2 + 1 ≤ 2 ^ 40` with `n ≡ 31, 38 (mod 121)`), and the step `R3.H3.R1.H1`
(reduction by para1lel, proof by chrisneeley: odd prime exponents `k` with `2 ^ k ≤ n`,
`10000 < n ≤ 10 ^ 6`).  The code below is written again from Mathlib alone.  It covers the
indices `n = 3 * v ^ 2 + 1` and `n = 3 ^ r * 11 ^ s * b ^ k + 1` up to `2 ^ 80`, and every
`4 < n ≤ 2 ^ 40 + 1` for the exponents that have a prime factor `≤ 37`. -/

/-- `sres q m` is the residue of `S(m)` modulo `q`, a natural number below `q`, computed with
the recurrence `S(m+1) = 1 - (m+1) * S(m)`. -/
def sres (q : ℕ) : ℕ → ℕ
  | 0 => 1 % q
  | m + 1 => (1 + (q - 1) * ((m + 1) * sres q m)) % q

theorem sres_lt {q : ℕ} (hq : 0 < q) (m : ℕ) : sres q m < q := by
  cases m with
  | zero => exact Nat.mod_lt _ hq
  | succ m => exact Nat.mod_lt _ hq

theorem sres_cast {q : ℕ} (hq : 0 < q) (m : ℕ) : (sres q m : ZMod q) = signedMod q m := by
  have hq1 : ((q - 1 : ℕ) : ZMod q) = -1 := by
    have h : ((q - 1 : ℕ) : ZMod q) + 1 = 0 := by
      calc
        ((q - 1 : ℕ) : ZMod q) + 1 = ((q - 1 + 1 : ℕ) : ZMod q) := by simp
        _ = 0 := by rw [show q - 1 + 1 = q by omega, ZMod.natCast_self]
    linear_combination h
  induction m with
  | zero => rw [sres, ZMod.natCast_mod, Nat.cast_one, signedMod_zero]
  | succ m ih =>
    rw [sres, ZMod.natCast_mod, signedMod_succ, ← ih]
    push_cast
    rw [hq1]
    ring

/-- `q ∣ D(n)` if and only if the computed residue is zero. -/
theorem sres_eq_zero_iff {q : ℕ} (hq : 0 < q) (n : ℕ) :
    sres q n = 0 ↔ q ∣ numDerangements n := by
  rw [← ZMod.natCast_eq_zero_iff (numDerangements n) q, cast_numDerangements, ← sres_cast hq]
  constructor
  · intro h
    rw [h, Nat.cast_zero, mul_zero]
  · intro h
    have h' : ((sres q n : ℕ) : ZMod q) = 0 := by
      rcases neg_one_pow_eq_or (R := ZMod q) n with h1 | h1 <;> rw [h1] at h <;> simpa using h
    exact Nat.eq_zero_of_dvd_of_lt ((ZMod.natCast_eq_zero_iff _ _).mp h') (sres_lt hq n)

/-- The test on a residue `c`: it is not zero and `c ^ ((q-1)/k)` is not 1 modulo `q`. -/
def exclRes (k q : ℕ) : ℕ → Bool
  | 0 => false
  | c + 1 => (c + 1) ^ ((q - 1) / k) % q != 1

theorem exclRes_spec {k q c : ℕ} (h : exclRes k q c = true) :
    c ≠ 0 ∧ c ^ ((q - 1) / k) % q ≠ 1 := by
  cases c with
  | zero => simp [exclRes] at h
  | succ c => exact ⟨Nat.succ_ne_zero c, by simpa [exclRes] using h⟩

/-- `excl k q n`: the modulus `q` shows that `D(n)` is not a `k`-th power.  The conditions are
`k ∣ q - 1`, `n * ((q-1)/k)` even (so that the sign `(-1)^n` does not matter), and the test
`exclRes` on the residue of `S(n)`. -/
def excl (k q n : ℕ) : Bool :=
  (q - 1) % k == 0 && (n * ((q - 1) / k)) % 2 == 0 && exclRes k q (sres q (n % q))

theorem not_pow_of_excl {k q n : ℕ} (hq : q.Prime) (h : excl k q n = true) (a : ℕ) :
    numDerangements n ≠ a ^ k := by
  have := Fact.mk hq
  simp only [excl, Bool.and_eq_true, beq_iff_eq] at h
  obtain ⟨⟨hk, heven⟩, hres⟩ := h
  obtain ⟨hc0, hpow⟩ := exclRes_spec hres
  intro hD
  have hke : k * ((q - 1) / k) = q - 1 := Nat.mul_div_cancel' (Nat.dvd_of_mod_eq_zero hk)
  have hk0 : k ≠ 0 := by
    rintro rfl
    have := hq.two_le
    omega
  have hcast : (a : ZMod q) ^ k = (-1) ^ n * (sres q (n % q) : ZMod q) := by
    have h1 := cast_numDerangements q n
    rw [hD] at h1
    have h2 : signedMod q n = signedMod q (n % q) := by
      conv_lhs => rw [← Nat.mod_add_div n q]
      exact signedMod_add_mul hq.pos _ _
    rw [h2, ← sres_cast hq.pos] at h1
    push_cast at h1
    exact h1
  have hcne : (sres q (n % q) : ZMod q) ≠ 0 := by
    intro h0
    exact hc0 (Nat.eq_zero_of_dvd_of_lt ((ZMod.natCast_eq_zero_iff _ _).mp h0)
      (sres_lt hq.pos _))
  have ha : (a : ZMod q) ≠ 0 := by
    intro h0
    rw [h0, zero_pow hk0] at hcast
    rcases neg_one_pow_eq_or (R := ZMod q) n with h1 | h1 <;> rw [h1] at hcast <;>
      exact hcne (by simpa using hcast.symm)
  have hfermat : (a : ZMod q) ^ (q - 1) = 1 := ZMod.pow_card_sub_one_eq_one ha
  have hone : (sres q (n % q) : ZMod q) ^ ((q - 1) / k) = 1 := by
    have h3 : ((a : ZMod q) ^ k) ^ ((q - 1) / k) = 1 := by rw [← pow_mul, hke, hfermat]
    rw [hcast, mul_pow, ← pow_mul, (Nat.even_iff.mpr heven).neg_one_pow, one_mul] at h3
    exact h3
  have hnat : ((sres q (n % q) ^ ((q - 1) / k) : ℕ) : ZMod q) = ((1 : ℕ) : ZMod q) := by
    push_cast
    exact hone
  have hmod := (ZMod.natCast_eq_natCast_iff' _ _ _).mp hnat
  rw [Nat.mod_eq_of_lt hq.one_lt] at hmod
  exact hpow hmod

/-- One of the moduli in the list `W` shows that `D(n)` is not a `k`-th power. -/
def exclAny (k : ℕ) (W : List ℕ) (n : ℕ) : Bool := W.any fun q => excl k q n

theorem not_pow_of_exclAny {k : ℕ} {W : List ℕ} (hW : ∀ q ∈ W, q.Prime) {n : ℕ}
    (h : exclAny k W n = true) (a : ℕ) : numDerangements n ≠ a ^ k := by
  obtain ⟨q, hqW, hq⟩ := List.any_eq_true.mp h
  exact not_pow_of_excl (hW q hqW) hq a

/-- `allBelow f m`: `f i` holds for all `i < m`. -/
def allBelow (f : ℕ → Bool) : ℕ → Bool
  | 0 => true
  | m + 1 => f m && allBelow f m

theorem allBelow_spec {f : ℕ → Bool} : ∀ {m : ℕ}, allBelow f m = true → ∀ i < m, f i = true
  | 0, _, i, hi => absurd hi (Nat.not_lt_zero i)
  | m + 1, h, i, hi => by
    rw [allBelow, Bool.and_eq_true] at h
    rcases Nat.lt_succ_iff_lt_or_eq.mp hi with hlt | rfl
    · exact allBelow_spec h.2 i hlt
    · exact h.1

/-- `withVal m f = f m`; written so that the kernel evaluates `m` to a numeral first. -/
def withVal (m : ℕ) (f : ℕ → Bool) : Bool :=
  match m with
  | 0 => f 0
  | j + 1 => f (j + 1)

theorem withVal_eq (m : ℕ) (f : ℕ → Bool) : withVal m f = f m := by
  cases m <;> rfl

/-! ### Indices `4 < n ≤ 100`

For each such `n` the list `smallData` names a prime `p` and its exact exponent `v` in `D(n)`.
In 93 cases `v = 1`, which already excludes every exponent `k ≥ 2`.  In the other three cases
(`n = 45, 65, 76`) every divisor `k ≥ 2` of `v` is excluded by a modulus from `Wsmall`. -/

/-- `p ^ v` divides `D(n)` exactly, `v ≥ 1`, and every `l ≥ 2` dividing `v` is excluded as an
exponent by a modulus from `W`. -/
def smallCert (n p v : ℕ) (W : List ℕ) : Bool :=
  v != 0 && sres (p ^ v) n == 0 && sres (p ^ (v + 1)) n != 0 &&
    allBelow (fun l => decide (l < 2) || v % l != 0 || exclAny l W n) (v + 1)

theorem not_pow_of_smallCert {n p v : ℕ} {W : List ℕ} (hp : p.Prime) (hW : ∀ q ∈ W, q.Prime)
    (h : smallCert n p v W = true) {a k : ℕ} (hk : 2 ≤ k) : numDerangements n ≠ a ^ k := by
  simp only [smallCert, Bool.and_eq_true, bne_iff_ne, ne_eq, beq_iff_eq] at h
  obtain ⟨⟨⟨hv0, hdvd⟩, hndvd⟩, hall⟩ := h
  intro hD
  have hpv : p ^ v ∣ numDerangements n := (sres_eq_zero_iff (pow_pos hp.pos _) n).mp hdvd
  have hpv1 : ¬ p ^ (v + 1) ∣ numDerangements n := fun hd =>
    hndvd ((sres_eq_zero_iff (pow_pos hp.pos _) n).mpr hd)
  have hD0 : numDerangements n ≠ 0 := fun h0 => hpv1 (h0 ▸ dvd_zero _)
  have hle : v ≤ (numDerangements n).factorization p :=
    (hp.pow_dvd_iff_le_factorization hD0).mp hpv
  have hlt : ¬ v + 1 ≤ (numDerangements n).factorization p := fun hh =>
    hpv1 ((hp.pow_dvd_iff_le_factorization hD0).mpr hh)
  have hfac : (numDerangements n).factorization p = k * a.factorization p := by
    rw [hD, Nat.factorization_pow]
    rfl
  have hkv : k ∣ v := ⟨a.factorization p, by omega⟩
  have hkle : k ≤ v := Nat.le_of_dvd (Nat.pos_of_ne_zero hv0) hkv
  have hk' := allBelow_spec hall k (by omega)
  simp only [Bool.or_eq_true, decide_eq_true_eq, bne_iff_ne, ne_eq] at hk'
  rcases hk' with (hlt2 | hmod) | hex
  · omega
  · exact hmod (Nat.mod_eq_zero_of_dvd hkv)
  · exact not_pow_of_exclAny hW hex a hD

/-- The certificates `(p, v)` for `n = 5, 6, ..., 100`, in this order. -/
def smallData : List (ℕ × ℕ) := [
  (11, 1), (5, 1), (2, 1), (7, 1), (11, 1), (16481, 1), (2, 1), (1456321, 1), (457, 1), (13, 1),
  (2, 1), (5, 1), (17713, 1), (17, 1), (2, 1), (11, 1), (5, 1), (7, 1), (2, 1), (23, 1),
  (109, 1), (37, 1), (2, 1), (31, 1), (7, 1), (29, 1), (2, 1), (31, 1), (97, 1), (13, 1), (2, 1),
  (5, 1), (41, 1), (37, 1), (2, 1), (13, 1), (5, 1), (11, 1), (2, 1), (43, 1), (2, 2), (5, 1),
  (2, 1), (47, 1), (11, 1), (41, 1), (2, 1), (17, 1), (11, 1), (53, 1), (2, 1), (5, 1), (7, 1),
  (19, 1), (2, 1), (11, 1), (5, 1), (61, 1), (2, 1), (7, 1), (2, 6), (5, 1), (2, 1), (67, 1),
  (17, 1), (23, 1), (2, 1), (71, 1), (13, 1), (73, 1), (2, 1), (3, 2), (19, 1), (7, 1), (2, 1),
  (79, 1), (5, 1), (11, 1), (2, 1), (83, 1), (7, 1), (5, 1), (2, 1), (29, 1), (1033, 1), (31, 1),
  (2, 1), (7, 1), (11, 1), (31, 1), (2, 1), (5, 1), (11, 1), (97, 1), (2, 1), (37, 1)]

theorem smallData_prime : ∀ x ∈ smallData, x.1.Prime := by
  norm_num [smallData]

def Wsmall : List ℕ := [7, 13, 17, 19, 73]

theorem Wsmall_prime : ∀ q ∈ Wsmall, q.Prime := by
  norm_num [Wsmall]

/-- `smallCert` for the indices `n, n + 1, ...` and the entries of the list, in order. -/
def smallLoop (W : List ℕ) : List (ℕ × ℕ) → ℕ → Bool
  | [], _ => true
  | (p, v) :: t, n => smallCert n p v W && smallLoop W t (n + 1)

theorem smallLoop_sound {W : List ℕ} (hW : ∀ q ∈ W, q.Prime) :
    ∀ (L : List (ℕ × ℕ)) (n0 : ℕ), (∀ x ∈ L, x.1.Prime) → smallLoop W L n0 = true →
      ∀ n, n0 ≤ n → n < n0 + L.length → ∀ a k : ℕ, 2 ≤ k → numDerangements n ≠ a ^ k
  | [], n0, _, _, n, h1, h2 => by
    simp only [List.length_nil, add_zero] at h2
    omega
  | (p, v) :: t, n0, hP, h, n, h1, h2 => by
    rw [smallLoop, Bool.and_eq_true] at h
    intro a k hk
    rcases Nat.eq_or_lt_of_le h1 with rfl | hlt
    · exact not_pow_of_smallCert (hP (p, v) List.mem_cons_self) hW h.1 hk
    · refine smallLoop_sound hW t (n0 + 1) (fun x hx => hP x (List.mem_cons_of_mem _ hx)) h.2 n
        hlt ?_ a k hk
      simp only [List.length_cons] at h2
      omega

theorem smallLoop_ok : smallLoop Wsmall smallData 5 = true := by decide +kernel

/-- **`D(n)` is not a perfect power for `4 < n ≤ 100`.**  No hypothesis. -/
theorem small_range {n a k : ℕ} (hn : 4 < n) (hn100 : n ≤ 100) (hk : 2 ≤ k) :
    numDerangements n ≠ a ^ k := by
  have hlen : smallData.length = 96 := by decide
  exact smallLoop_sound Wsmall_prime smallData 5 smallData_prime smallLoop_ok n (by omega)
    (by omega) a k hk

/-! ## A sieve on whole blocks of indices

The test above treats one index at a time.  Here a block of indices is one natural number:
bit `j` stands for the index `ρ + M * j`.  The test with a prime `q` is periodic in the index
with period `q`, so the indices that the test does not exclude form a periodic bit pattern, and
testing a whole block with `q` is one "and" of two numbers.  The kernel computes with natural
numbers of any size, so one block holds millions of indices.

An index `i` stands for `n = f i`, where `f` respects congruences (for example a polynomial).
The primes of a search (`Cfg`) have three roles.  The primes in `flat` and `nested` form a
wheel: their product `M` splits the indices into classes modulo `M`, and a class in which one
of these primes excludes every index is dropped at once.  For each remaining class `ρ` the
block `ρ, ρ + M, ρ + 2 * M, …` is tested with the primes in `groups`, several primes at a time:
the pattern of a group with product `Q` has period `Q` in `j`, and the class `ρ` reads it from
the position `t0` with `M * t0 ≡ ρ (mod Q)`.  The search succeeds when every block ends empty.
`Cfg.sound` says that a successful search excludes every index.

Ranges of numbers as the bits of one natural number, combined by "and" and by shifts and checked
by the kernel, are in use in the Left to Solve repository for other problems: for example in
the reduction `R1` of problem `oeis-a000720` by EmadY (28 Nov 2026: a sieve of Eratosthenes
with periodic masks) and in the reduction `R1.H1.R1.H2.R1` of problem
`Erdos11.erdos_11.variants.finite_bound2` by lettucrisp (9 Dec 2026: a segmented sieve for
square divisors).  In the proof tree of this problem, the reduction `R1.H2.R1.H3.R2` by ryouiki
uses a table of the allowed residues as the bits of one number, one index at a time.

A search is cut into segments (`Cfg.seg`), one theorem each: the kernel keeps the intermediate
numbers of one theorem until that theorem is checked. -/

/-- `withValN m f = f m`; written so that the kernel evaluates `m` to a numeral first. -/
def withValN (m : ℕ) (f : ℕ → ℕ) : ℕ :=
  match m with
  | 0 => f 0
  | j + 1 => f (j + 1)

theorem withValN_eq (m : ℕ) (f : ℕ → ℕ) : withValN m f = f m := by
  cases m <;> rfl

/-- One pass over the residues `r, r+1, …`: `s` is the residue of `S(r)` modulo `q`, and bit `r`
of the result is set if and only if the test `exclRes` does not exclude it. -/
def survLoop (k q : ℕ) : ℕ → ℕ → ℕ → ℕ → ℕ
  | 0, _, _, acc => acc
  | fuel + 1, r, s, acc =>
      withValN ((1 + (q - 1) * ((r + 1) * s)) % q) fun s' =>
      withValN (bif exclRes k q s then acc else acc ||| (1 <<< r)) fun acc' =>
        survLoop k q fuel (r + 1) s' acc'

theorem survLoop_testBit (k q : ℕ) : ∀ (fuel r acc : ℕ),
    (∀ i, r ≤ i → acc.testBit i = false) →
    ∀ i, (survLoop k q fuel r (sres q r) acc).testBit i =
      if i < r then acc.testBit i else (decide (i < r + fuel) && !exclRes k q (sres q i)) := by
  intro fuel
  induction fuel with
  | zero =>
    intro r acc hacc i
    rw [survLoop]
    by_cases hi : i < r
    · simp [hi]
    · simp [hi, hacc i (by omega)]
  | succ fuel ih =>
    intro r acc hacc i
    rw [survLoop, withValN_eq, withValN_eq]
    have hs : (1 + (q - 1) * ((r + 1) * sres q r)) % q = sres q (r + 1) := rfl
    rw [hs]
    have hbit : ∀ j, (1 <<< r : ℕ).testBit j = decide (r = j) := by
      intro j
      rw [Nat.one_shiftLeft, Nat.testBit_two_pow]
    have hacc' : ∀ j, r + 1 ≤ j →
        (bif exclRes k q (sres q r) then acc else acc ||| (1 <<< r)).testBit j = false := by
      intro j hj
      cases hex : exclRes k q (sres q r)
      · simp only [cond_false]
        rw [Nat.testBit_or, hacc j (by omega), hbit]
        simp
        omega
      · simp only [cond_true]
        exact hacc j (by omega)
    rw [ih (r + 1) _ hacc' i]
    by_cases h1 : i < r
    · have h2 : i < r + 1 := by omega
      rw [if_pos h1, if_pos h2]
      cases hex : exclRes k q (sres q r)
      · simp only [cond_false]
        rw [Nat.testBit_or, hbit]
        have : ¬ r = i := by omega
        simp [this]
      · simp only [cond_true]
    · rw [if_neg h1]
      by_cases h2 : i = r
      · subst h2
        rw [if_pos (by omega)]
        cases hex : exclRes k q (sres q i)
        · simp only [cond_false]
          rw [Nat.testBit_or, hbit]
          simp
        · simp only [cond_true]
          rw [hacc i (by omega)]
          simp
      · rw [if_neg (by omega)]
        have : (i < r + 1 + fuel) ↔ (i < r + (fuel + 1)) := by omega
        simp [this]

/-- Bit `r < q` of `survPat k q` is set if and only if the residue of `S(r)` modulo `q` is not
excluded as a `k`-th power. -/
def survPat (k q : ℕ) : ℕ := survLoop k q q 0 (1 % q) 0

theorem survPat_testBit (k q r : ℕ) :
    (survPat k q).testBit r = (decide (r < q) && !exclRes k q (sres q r)) := by
  have h := survLoop_testBit k q q 0 0 (fun i _ => Nat.zero_testBit i) r
  have h0 : sres q 0 = 1 % q := rfl
  rw [h0] at h
  rw [survPat, h]
  simp

/-- The number whose bit `i < m` is `g i`. -/
def patBits (g : ℕ → Bool) : ℕ → ℕ
  | 0 => 0
  | m + 1 => bif g m then patBits g m ||| (1 <<< m) else patBits g m

theorem patBits_testBit (g : ℕ → Bool) : ∀ m i, (patBits g m).testBit i = (decide (i < m) && g i) := by
  intro m
  induction m with
  | zero => intro i; simp [patBits]
  | succ m ih =>
    intro i
    rw [patBits]
    cases hg : g m
    · simp only [cond_false]
      rw [ih]
      by_cases h : i = m
      · subst h; simp [hg]
      · have : (i < m + 1) ↔ (i < m) := by omega
        simp [this]
    · simp only [cond_true]
      rw [Nat.testBit_or, ih, Nat.one_shiftLeft, Nat.testBit_two_pow]
      by_cases h : i = m
      · subst h; simp [hg]
      · have h1 : (i < m + 1) ↔ (i < m) := by omega
        have h2 : ¬ m = i := fun h' => h h'.symm
        simp [h1, h2]

theorem patBits_lt (g : ℕ → Bool) : ∀ m, patBits g m < 2 ^ m := by
  intro m
  induction m with
  | zero => simp [patBits]
  | succ m ih =>
    rw [patBits]
    have h1 : patBits g m < 2 ^ (m + 1) := lt_of_lt_of_le ih (Nat.pow_le_pow_right (by decide) (by omega))
    cases g m
    · simpa using h1
    · simp only [cond_true]
      apply Nat.or_lt_two_pow h1
      rw [Nat.one_shiftLeft]
      exact Nat.pow_lt_pow_right (by decide) (by omega)

/-- The pattern of a prime `q` in the index: bit `i < q` says that the index `i` is not
excluded by `q`. -/
def ipat (k : ℕ) (f : ℕ → ℕ) (q : ℕ) : ℕ :=
  withValN (survPat k q) fun a => patBits (fun i => a.testBit (f i % q)) q

theorem ipat_testBit (k : ℕ) (f : ℕ → ℕ) {q r : ℕ} (hr : r < q) :
    (ipat k f q).testBit r = (survPat k q).testBit (f r % q) := by
  rw [ipat, withValN_eq, patBits_testBit]
  simp [hr]

/-- The same pattern along a progression of step `M`: bit `t < q` belongs to the index `M * t`. -/
def jpat (k : ℕ) (f : ℕ → ℕ) (M q : ℕ) : ℕ :=
  withValN (ipat k f q) fun p => patBits (fun t => p.testBit ((M * t) % q)) q

theorem jpat_testBit (k : ℕ) (f : ℕ → ℕ) (M : ℕ) {q t : ℕ} (ht : t < q) :
    (jpat k f M q).testBit t = (ipat k f q).testBit ((M * t) % q) := by
  rw [jpat, withValN_eq, patBits_testBit]
  simp [ht]

theorem jpat_lt (k : ℕ) (f : ℕ → ℕ) (M q : ℕ) : jpat k f M q < 2 ^ q := by
  rw [jpat, withValN_eq]
  exact patBits_lt _ q

/-- `dbl q x t` repeats the `q` lowest bits of `x` `2 ^ t` times. -/
def dblStep (q t y : ℕ) : ℕ := y ||| (y <<< (q * 2 ^ t))

def dbl (q x : ℕ) : ℕ → ℕ
  | 0 => x
  | t + 1 => dblStep q t (dbl q x t)

theorem dbl_lt {q x : ℕ} (hx : x < 2 ^ q) : ∀ t, dbl q x t < 2 ^ (q * 2 ^ t) := by
  intro t
  induction t with
  | zero => simpa [dbl] using hx
  | succ t ih =>
    rw [dbl, dblStep]
    have hexp : q * 2 ^ (t + 1) = q * 2 ^ t + q * 2 ^ t := by ring
    rw [hexp]
    apply Nat.or_lt_two_pow
    · exact lt_of_lt_of_le ih (Nat.pow_le_pow_right (by decide) (by omega))
    · rw [Nat.shiftLeft_eq, Nat.pow_add]
      exact Nat.mul_lt_mul_of_lt_of_le ih le_rfl (by positivity)

theorem dbl_testBit {q x : ℕ} (hx : x < 2 ^ q) :
    ∀ t i, i < q * 2 ^ t → (dbl q x t).testBit i = x.testBit (i % q) := by
  intro t
  induction t with
  | zero =>
    intro i hi
    rw [dbl, Nat.mod_eq_of_lt (by simpa using hi)]
  | succ t ih =>
    intro i hi
    rw [dbl, dblStep, Nat.testBit_or, Nat.testBit_shiftLeft]
    have hexp : q * 2 ^ (t + 1) = q * 2 ^ t + q * 2 ^ t := by ring
    by_cases h : i < q * 2 ^ t
    · rw [ih i h]
      have : ¬ i ≥ q * 2 ^ t := by omega
      simp [this]
    · have h1 : (dbl q x t).testBit i = false :=
        Nat.testBit_lt_two_pow (lt_of_lt_of_le (dbl_lt hx t) (Nat.pow_le_pow_right (by decide) (by omega)))
      have h2 : i - q * 2 ^ t < q * 2 ^ t := by omega
      have h3 : (i - q * 2 ^ t) % q = i % q := by
        have : i = (i - q * 2 ^ t) + q * 2 ^ t := by omega
        conv_rhs => rw [this, Nat.add_mul_mod_self_left]
      rw [h1, ih _ h2, h3]
      have : i ≥ q * 2 ^ t := by omega
      simp [this]

/-- The number of doublings that gives at least `L` bits. -/
def tof (L q : ℕ) : ℕ := Nat.log2 (L / q) + 1

theorem tof_spec {L q : ℕ} (hq : 0 < q) : L < q * 2 ^ tof L q := by
  have h : L / q < 2 ^ tof L q := Nat.lt_log2_self
  rw [Nat.div_lt_iff_lt_mul hq] at h
  rwa [Nat.mul_comm]

/-- The pattern of the prime `q` along the progression of step `M`, at least `L` bits long. -/
def repMask (k : ℕ) (f : ℕ → ℕ) (M L q : ℕ) : ℕ := dbl q (jpat k f M q) (tof L q)

theorem repMask_testBit (k : ℕ) (f : ℕ → ℕ) (M : ℕ) {L q i : ℕ} (hq : 0 < q) (hi : i < L) :
    (repMask k f M L q).testBit i = (jpat k f M q).testBit (i % q) :=
  dbl_testBit (jpat_lt k f M q) _ i (lt_trans hi (tof_spec hq))

/-- The "and" of the patterns of the primes in `G`, cut to `L` bits. -/
def groupMask (k : ℕ) (f : ℕ → ℕ) (M L : ℕ) : List ℕ → ℕ
  | [] => (1 <<< L) - 1
  | q :: G => repMask k f M L q &&& groupMask k f M L G

theorem groupMask_testBit_false (k : ℕ) (f : ℕ → ℕ) (M : ℕ) {L i : ℕ} (hi : i < L) :
    ∀ G : List ℕ, (∀ q ∈ G, 0 < q) → (groupMask k f M L G).testBit i = false →
      ∃ q ∈ G, (jpat k f M q).testBit (i % q) = false := by
  intro G
  induction G with
  | nil =>
    intro _ h
    rw [groupMask, Nat.one_shiftLeft, Nat.testBit_two_pow_sub_one] at h
    simp [hi] at h
  | cons q G ih =>
    intro hG h
    rw [groupMask, Nat.testBit_and, Bool.and_eq_false_iff] at h
    rcases h with h | h
    · refine ⟨q, List.mem_cons_self, ?_⟩
      rwa [repMask_testBit k f M (hG q List.mem_cons_self) hi] at h
    · obtain ⟨q', hq', hbit⟩ := ih (fun q' hq' => hG q' (List.mem_cons_of_mem _ hq')) h
      exact ⟨q', List.mem_cons_of_mem _ hq', hbit⟩

/-- An inverse of `M` modulo the product `Q` of the distinct primes in `G` (Chinese remainder
theorem with Fermat inverses).  Nothing is proved about it: its use is checked where it is used. -/
def invMod (M Q : ℕ) (G : List ℕ) : ℕ :=
  (G.foldl (fun acc q =>
    acc + ((M % q) ^ (q - 2) % q) * (Q / q) * (((Q / q) % q) ^ (q - 2) % q)) 0) % Q

/-- A group of primes: the product `Q`, an inverse of `M` modulo `Q`, the pattern with
`J + Q` bits. -/
def mkEntry (k : ℕ) (f : ℕ → ℕ) (M J : ℕ) (G : List ℕ) : ℕ × ℕ × ℕ :=
  (G.prod, invMod M G.prod G, groupMask k f M (J + G.prod) G)

/-- The block of the indices `ρ + M * j`: each group removes the bits of the indices it
excludes.  The loop stops when no bit is left. -/
def classFold (M ρ : ℕ) : List (ℕ × ℕ × ℕ) → ℕ → ℕ
  | [], acc => acc
  | (Q, inv, rep) :: rest, acc =>
      bif Nat.beq acc 0 then 0
      else bif Nat.beq ((M * ((ρ * inv) % Q)) % Q) (ρ % Q)
        then classFold M ρ rest (acc &&& (rep >>> ((ρ * inv) % Q)))
        else acc

theorem classFold_testBit (M ρ : ℕ) : ∀ (es : List (ℕ × ℕ × ℕ)) (acc j : ℕ),
    (classFold M ρ es acc).testBit j = false → acc.testBit j = true →
    ∃ e ∈ es, (M * ((ρ * e.2.1) % e.1)) % e.1 = ρ % e.1 ∧
      (e.2.2 >>> ((ρ * e.2.1) % e.1)).testBit j = false := by
  intro es
  induction es with
  | nil =>
    intro acc j h1 h2
    rw [classFold] at h1
    rw [h1] at h2
    exact absurd h2 (by decide)
  | cons e es ih =>
    intro acc j h1 h2
    obtain ⟨Q, inv, rep⟩ := e
    rw [classFold] at h1
    cases hz : Nat.beq acc 0
    · rw [hz] at h1
      simp only [cond_false] at h1
      cases hc : Nat.beq ((M * ((ρ * inv) % Q)) % Q) (ρ % Q)
      · rw [hc] at h1
        simp only [cond_false] at h1
        rw [h1] at h2
        exact absurd h2 (by decide)
      · rw [hc] at h1
        simp only [cond_true] at h1
        have hc' : (M * ((ρ * inv) % Q)) % Q = ρ % Q := Nat.eq_of_beq_eq_true hc
        cases hb : (rep >>> ((ρ * inv) % Q)).testBit j
        · exact ⟨(Q, inv, rep), List.mem_cons_self, hc', hb⟩
        · have h3 : (acc &&& (rep >>> ((ρ * inv) % Q))).testBit j = true := by
            rw [Nat.testBit_and, h2, hb]
            rfl
          obtain ⟨e', he', hres⟩ := ih _ j h1 h3
          exact ⟨e', List.mem_cons_of_mem _ he', hres⟩
    · have : acc = 0 := Nat.eq_of_beq_eq_true hz
      rw [this, Nat.zero_testBit] at h2
      exact absurd h2 (by decide)

/-- The bits `s ≤ j < J`. -/
def initMask (J s : ℕ) : ℕ := ((1 <<< (J - s)) - 1) <<< s

theorem initMask_testBit {J s j : ℕ} (hs : s ≤ j) (hj : j < J) : (initMask J s).testBit j = true := by
  rw [initMask, Nat.testBit_shiftLeft, Nat.one_shiftLeft, Nat.testBit_two_pow_sub_one]
  have h1 : j ≥ s := hs
  have h2 : j - s < J - s := by omega
  simp [h1, h2]

/-- All indices `ρ + M * j` with `j < J` are excluded, except the indices below `S0`: these
are the first `(S0 - ρ + (M - 1)) / M` of the class. -/
def classOK (M J S0 : ℕ) (entries : List (ℕ × ℕ × ℕ)) (ρ : ℕ) : Bool :=
  Nat.beq (classFold M ρ entries (initMask J ((S0 - ρ + (M - 1)) / M))) 0

/-- The wheel: for a prime `q` and the product `M` of the earlier wheel primes, the classes
`ρ + M * s` modulo `M * q`. -/
def mkWheel (k : ℕ) (f : ℕ → ℕ) : List ℕ → ℕ → List (ℕ × ℕ × ℕ)
  | [], _ => []
  | q :: rest, M => (q, ipat k f q, M) :: mkWheel k f rest (M * q)

def wheelRec (leaf : ℕ → Bool) : List (ℕ × ℕ × ℕ) → ℕ → Bool
  | [], ρ => leaf ρ
  | (q, p, M) :: rest, ρ =>
      allBelow (fun s => withVal (ρ + M * s) fun ρ' =>
        !(p.testBit (ρ' % q)) || wheelRec leaf rest ρ') q

theorem wheelRec_sound (k : ℕ) (f : ℕ → ℕ) (leaf : ℕ → Bool) :
    ∀ (L : List ℕ) (Mc ρ : ℕ), (∀ q ∈ L, 0 < q) →
      wheelRec leaf (mkWheel k f L Mc) ρ = true → ∀ u : ℕ,
        (∃ q ∈ L, (ipat k f q).testBit ((ρ + Mc * u) % q) = false) ∨
          ∃ ρ' u', ρ + Mc * u = ρ' + (Mc * L.prod) * u' ∧ leaf ρ' = true := by
  intro L
  induction L with
  | nil =>
    intro Mc ρ _ h u
    rw [mkWheel, wheelRec] at h
    exact Or.inr ⟨ρ, u, by simp, h⟩
  | cons q rest ih =>
    intro Mc ρ hpos h u
    have hq : 0 < q := hpos q List.mem_cons_self
    rw [mkWheel, wheelRec] at h
    have h1 := allBelow_spec h (u % q) (Nat.mod_lt _ hq)
    rw [withVal_eq, Bool.or_eq_true] at h1
    have hu : u = q * (u / q) + u % q := (Nat.div_add_mod u q).symm
    have hidx : ρ + Mc * u = (ρ + Mc * (u % q)) + (Mc * q) * (u / q) := by
      conv_lhs => rw [hu]
      ring
    rcases h1 with h1 | h1
    · left
      refine ⟨q, List.mem_cons_self, ?_⟩
      have hmod : (ρ + Mc * u) % q = (ρ + Mc * (u % q)) % q := by
        rw [hidx, Nat.mul_assoc, Nat.mul_comm q, ← Nat.mul_assoc, Nat.add_mul_mod_self_right]
      rw [hmod]
      simpa using h1
    · rcases ih (Mc * q) (ρ + Mc * (u % q)) (fun q' hq' => hpos q' (List.mem_cons_of_mem _ hq')) h1
        (u / q) with ⟨q', hq', hbit⟩ | ⟨ρ', u', heq, hleaf⟩
      · left
        exact ⟨q', List.mem_cons_of_mem _ hq', by rw [hidx]; exact hbit⟩
      · right
        refine ⟨ρ', u', ?_, hleaf⟩
        rw [hidx, heq, List.prod_cons]
        ring

/-- The first wheel primes are tested for every residue `ρ` separately. -/
def flatKill (pats : List (ℕ × ℕ)) (ρ : ℕ) : Bool := pats.any fun e => !(e.2.testBit (ρ % e.1))

/-- A search: the exponent `k`, the map `f` from indices to `n`, the wheel primes (`flat`,
then `nested`), the groups of the other primes, the bound `I` for the indices, and the number
`S0` of first indices that are left out. -/
structure Cfg where
  k : ℕ
  f : ℕ → ℕ
  flat : List ℕ
  nested : List ℕ
  groups : List (List ℕ)
  I : ℕ
  S0 : ℕ

def Cfg.Md (c : Cfg) : ℕ := c.flat.prod
def Cfg.M (c : Cfg) : ℕ := c.Md * c.nested.prod
def Cfg.J (c : Cfg) : ℕ := c.I / c.M + 1
def Cfg.entries (c : Cfg) : List (ℕ × ℕ × ℕ) := c.groups.map (mkEntry c.k c.f c.M c.J)
def Cfg.flatPats (c : Cfg) : List (ℕ × ℕ) := c.flat.map fun q => (q, ipat c.k c.f q)
def Cfg.wheel (c : Cfg) : List (ℕ × ℕ × ℕ) := mkWheel c.k c.f c.nested c.Md
def Cfg.leaf (c : Cfg) (ρ : ℕ) : Bool := classOK c.M c.J c.S0 c.entries ρ
def Cfg.top (c : Cfg) (ρ : ℕ) : Bool := flatKill c.flatPats ρ || wheelRec c.leaf c.wheel ρ
def Cfg.seg (c : Cfg) (lo len : ℕ) : Bool := allBelow (fun x => c.top (lo + x)) len
def Cfg.primes (c : Cfg) : List ℕ := c.flat ++ c.nested ++ c.groups.flatten

/-- The side condition that the kernel checks once: every prime is `≡ 1 (mod k)`. -/
def Cfg.side (c : Cfg) : Bool :=
  c.primes.all (fun q => (q - 1) % c.k == 0)

theorem Cfg.mod_of_side {c : Cfg} (h : c.side = true) : ∀ q ∈ c.primes, (q - 1) % c.k = 0 := by
  rw [Cfg.side, List.all_eq_true] at h
  exact fun q hq => by simpa using h q hq

/-- A zero bit of the pattern of `q` at the index `i` excludes `f i`. -/
theorem not_pow_of_ipat {k : ℕ} {f : ℕ → ℕ} {q i : ℕ} (hq : q.Prime) (hk : (q - 1) % k = 0)
    (hpar : (f i * ((q - 1) / k)) % 2 = 0)
    (hf : ∀ x y : ℕ, x % q = y % q → f x % q = f y % q)
    (hbit : (ipat k f q).testBit (i % q) = false) (a : ℕ) : numDerangements (f i) ≠ a ^ k := by
  have hlt : i % q < q := Nat.mod_lt _ hq.pos
  rw [ipat_testBit k f hlt, survPat_testBit] at hbit
  have hfi : f (i % q) % q = f i % q := hf _ _ (Nat.mod_mod _ _)
  rw [hfi] at hbit
  have hlt2 : f i % q < q := Nat.mod_lt _ hq.pos
  have hex : exclRes k q (sres q (f i % q)) = true := by
    simpa [hlt2] using hbit
  apply not_pow_of_excl hq
  rw [excl, hex]
  simp [hk, hpar]

/-- **Soundness of the sieve.**  If the kernel has evaluated `c.top ρ` to `true` for all
`ρ < c.Md`, then `D(f i)` is not a `k`-th power for `S0 ≤ i < I`. -/
theorem Cfg.sound (c : Cfg) (hprime : ∀ q ∈ c.primes, q.Prime)
    (hk' : ∀ q ∈ c.primes, (q - 1) % c.k = 0)
    (hpar : ∀ q ∈ c.primes, ∀ i, (c.f i * ((q - 1) / c.k)) % 2 = 0)
    (hf : ∀ q x y : ℕ, x % q = y % q → c.f x % q = c.f y % q)
    (hrun : ∀ ρ, ρ < c.Md → c.top ρ = true)
    {i : ℕ} (hS0 : c.S0 ≤ i) (hi : i < c.I) (a : ℕ) : numDerangements (c.f i) ≠ a ^ c.k := by
  have hflat : ∀ q ∈ c.flat, q ∈ c.primes := fun q hq => by
    rw [Cfg.primes]; simp [hq]
  have hnest : ∀ q ∈ c.nested, q ∈ c.primes := fun q hq => by
    rw [Cfg.primes]; simp [hq]
  have hgrp : ∀ G ∈ c.groups, ∀ q ∈ G, q ∈ c.primes := fun G hG q hq => by
    rw [Cfg.primes]
    simp only [List.mem_append, List.mem_flatten]
    exact Or.inr ⟨G, hG, hq⟩
  -- a zero bit at the index `i` finishes the proof
  have kill : ∀ q ∈ c.primes, (ipat c.k c.f q).testBit (i % q) = false →
      numDerangements (c.f i) ≠ a ^ c.k := fun q hq hbit =>
    not_pow_of_ipat (hprime q hq) (hk' q hq) (hpar q hq i) (hf q) hbit a
  have hMd : 0 < c.Md := by
    rw [Cfg.Md]
    exact List.prod_pos fun q hq => (hprime q (hflat q hq)).pos
  have hNp : 0 < c.nested.prod := List.prod_pos fun q hq => (hprime q (hnest q hq)).pos
  have hM : 0 < c.M := Nat.mul_pos hMd hNp
  have htop := hrun (i % c.Md) (Nat.mod_lt _ hMd)
  rw [Cfg.top, Bool.or_eq_true] at htop
  rcases htop with hflatk | hw
  · -- one of the first wheel primes
    rw [flatKill, List.any_eq_true] at hflatk
    obtain ⟨e, he, hbit⟩ := hflatk
    rw [Cfg.flatPats, List.mem_map] at he
    obtain ⟨q, hq, rfl⟩ := he
    have hdvd : q ∣ c.Md := List.dvd_prod hq
    have hmod : (i % c.Md) % q = i % q := Nat.mod_mod_of_dvd i hdvd
    simp only [hmod] at hbit
    exact kill q (hflat q hq) (by simpa using hbit)
  · have hw' := wheelRec_sound c.k c.f c.leaf c.nested c.Md (i % c.Md)
      (fun q hq => (hprime q (hnest q hq)).pos) hw (i / c.Md)
    have hi' : i % c.Md + c.Md * (i / c.Md) = i := Nat.mod_add_div i c.Md
    rw [hi'] at hw'
    rcases hw' with ⟨q, hq, hbit⟩ | ⟨ρ, u, heq, hleaf⟩
    · exact kill q (hnest q hq) hbit
    · -- the block of the class `ρ`
      have heq' : i = ρ + c.M * u := heq
      rw [Cfg.leaf, classOK] at hleaf
      have hzero := Nat.eq_of_beq_eq_true hleaf
      have hu : u < c.J := by
        rw [Cfg.J]
        have h1 : c.M * u ≤ i := by omega
        have h2 : u ≤ i / c.M := (Nat.le_div_iff_mul_le hM).mpr (by rwa [Nat.mul_comm] at h1)
        have h3 : i / c.M ≤ c.I / c.M := Nat.div_le_div_right (by omega)
        omega
      have hinit : (initMask c.J ((c.S0 - ρ + (c.M - 1)) / c.M)).testBit u = true := by
        apply initMask_testBit _ hu
        have h1 : c.S0 - ρ + (c.M - 1) < c.M * (u + 1) := by
          rw [Nat.mul_succ]
          omega
        exact Nat.lt_succ_iff.mp ((Nat.div_lt_iff_lt_mul hM).mpr (by rwa [Nat.mul_comm] at h1))
      obtain ⟨e, he, hchk, hbit⟩ := classFold_testBit c.M ρ c.entries _ u
        (by rw [hzero]; exact Nat.zero_testBit u) hinit
      rw [Cfg.entries, List.mem_map] at he
      obtain ⟨G, hG, rfl⟩ := he
      simp only [mkEntry] at hchk hbit
      have hGpos : ∀ q ∈ G, 0 < q := fun q hq => (hprime q (hgrp G hG q hq)).pos
      have hQ : 0 < G.prod := List.prod_pos hGpos
      set t0 := (ρ * invMod c.M G.prod G) % G.prod with ht0
      have ht0lt : t0 < G.prod := Nat.mod_lt _ hQ
      rw [Nat.testBit_shiftRight] at hbit
      obtain ⟨q, hq, hjbit⟩ := groupMask_testBit_false c.k c.f c.M (by omega : t0 + u < c.J + G.prod)
        G hGpos hbit
      have hqpos : 0 < q := hGpos q hq
      rw [jpat_testBit c.k c.f c.M (Nat.mod_lt _ hqpos)] at hjbit
      -- the index `M * ((t0 + u) % q)` is congruent to `i` modulo `q`
      have hdvd : q ∣ G.prod := List.dvd_prod hq
      have hchk' : (c.M * t0) % q = ρ % q := by
        have := congrArg (· % q) hchk
        simpa [Nat.mod_mod_of_dvd _ hdvd] using this
      have hcong : (c.M * ((t0 + u) % q)) % q = i % q := by
        rw [heq', Nat.mul_mod, Nat.mod_mod, ← Nat.mul_mod, Nat.mul_add, Nat.add_mod, hchk',
          ← Nat.add_mod]
      rw [hcong] at hjbit
      exact kill q (hgrp G hG q hq) hjbit

/-! ### Joining the segments of a run -/

theorem Cfg.seg_first {c : Cfg} {len : ℕ} (h : c.seg 0 len = true) :
    ∀ ρ, ρ < len → c.top ρ = true := by
  intro ρ hρ
  have h1 := allBelow_spec h ρ hρ
  simpa using h1

theorem Cfg.seg_step {c : Cfg} {lo len : ℕ} (hprev : ∀ ρ, ρ < lo → c.top ρ = true)
    (h : c.seg lo len = true) : ∀ ρ, ρ < lo + len → c.top ρ = true := by
  intro ρ hρ
  by_cases hlt : ρ < lo
  · exact hprev ρ hlt
  · have h1 := allBelow_spec h (ρ - lo) (by omega)
    have e : lo + (ρ - lo) = ρ := by omega
    simpa [e] using h1

/-! ### Side conditions that do not depend on the search -/

theorem par_of_even {n m : ℕ} (h : n % 2 = 0) : (n * m) % 2 = 0 := by
  rw [Nat.mul_mod, h]
  simp

/-- For an odd `k > 1` and a prime `q ≡ 1 (mod k)` the quotient `(q - 1) / k` is even. -/
theorem even_quot {k q : ℕ} (hk : k % 2 = 1) (hk1 : 1 < k) (hq : q.Prime)
    (hmod : (q - 1) % k = 0) : ((q - 1) / k) % 2 = 0 := by
  obtain ⟨m, hm⟩ := Nat.dvd_of_mod_eq_zero hmod
  have hq2 : q ≠ 2 := by
    rintro rfl
    have h1 : k ∣ 1 := Nat.dvd_of_mod_eq_zero hmod
    have h2 := Nat.le_of_dvd (by norm_num) h1
    omega
  have hqodd : q % 2 = 1 := by
    rcases hq.eq_two_or_odd with h | h
    · exact absurd h hq2
    · exact h
  have hq1 := hq.two_le
  have hkm : (k * m) % 2 = 0 := by rw [← hm]; omega
  rw [hm, Nat.mul_div_cancel_left m (by omega : 0 < k)]
  rw [Nat.mul_mod, hk] at hkm
  omega

theorem par_of_odd_exponent {k q n : ℕ} (hk : k % 2 = 1) (hk1 : 1 < k) (hq : q.Prime)
    (hmod : (q - 1) % k = 0) : (n * ((q - 1) / k)) % 2 = 0 := by
  rw [Nat.mul_mod, even_quot hk hk1 hq hmod]
  simp

/-! ### The families `n = 3 ^ r * 11 ^ s * b ^ k + 1` for one odd exponent `k`

One search for each pair `(r, s)` with `r, s < k`; all of them use the same primes.  The index
is `b`.  Left out are `b = 0` (`n = 1`) and, for `r = s = 0`, `b = 1` (`n = 2`). -/

def famCfg (k : ℕ) (flat : List ℕ) (groups : List (List ℕ)) (I r s : ℕ) : Cfg where
  k := k
  f := fun b => 3 ^ r * 11 ^ s * b ^ k + 1
  flat := flat
  nested := []
  groups := groups
  I := I
  S0 := if r = 0 ∧ s = 0 then 2 else 1

/-- The searches for all `r, s < k`. -/
def famAll (k : ℕ) (flat : List ℕ) (groups : List (List ℕ)) (I : ℕ) : Bool :=
  allBelow (fun r => allBelow (fun s => (famCfg k flat groups I r s).seg 0 flat.prod) k) k

theorem famAll_sound {k I X : ℕ} {flat : List ℕ} {groups : List (List ℕ)} (hk : k % 2 = 1)
    (hk1 : 1 < k) (hprime : ∀ q ∈ flat ++ groups.flatten, q.Prime)
    (hmod : ∀ q ∈ flat ++ groups.flatten, (q - 1) % k = 0)
    (hI : X < I ^ k) (h : famAll k flat groups I = true) {r s b a : ℕ} (hr : r < k) (hs : s < k)
    (hX : 3 ^ r * 11 ^ s * b ^ k + 1 ≤ X)
    (hD : numDerangements (3 ^ r * 11 ^ s * b ^ k + 1) = a ^ k) :
    3 ^ r * 11 ^ s * b ^ k + 1 ≤ 4 := by
  have hmem : ∀ q, q ∈ (famCfg k flat groups I r s).primes → q ∈ flat ++ groups.flatten := by
    intro q hq
    simpa [Cfg.primes, famCfg] using hq
  have hb : b < I := by
    by_contra hb
    have h1 : I ^ k ≤ b ^ k := Nat.pow_le_pow_left (by omega) k
    have h2 : b ^ k ≤ 3 ^ r * 11 ^ s * b ^ k := Nat.le_mul_of_pos_left _ (by positivity)
    omega
  have hrun : ∀ ρ, ρ < (famCfg k flat groups I r s).Md →
      (famCfg k flat groups I r s).top ρ = true :=
    Cfg.seg_first (allBelow_spec (allBelow_spec h r hr) s hs)
  by_contra hgt
  have hb0 : b ≠ 0 := by
    rintro rfl
    apply hgt
    rw [zero_pow (by omega), Nat.mul_zero]
    norm_num
  have hS0 : (famCfg k flat groups I r s).S0 ≤ b := by
    show (if r = 0 ∧ s = 0 then 2 else 1) ≤ b
    split_ifs with h00
    · obtain ⟨rfl, rfl⟩ := h00
      have hb1 : b ≠ 1 := by
        rintro rfl
        apply hgt
        norm_num
      omega
    · omega
  exact Cfg.sound (famCfg k flat groups I r s) (fun q hq => hprime q (hmem q hq))
    (fun q hq => hmod q (hmem q hq))
    (fun q hq i => par_of_odd_exponent hk hk1 (hprime q (hmem q hq)) (hmod q (hmem q hq)))
    (fun q x y hxy => Nat.ModEq.add_right 1 (Nat.ModEq.mul_left _ (Nat.ModEq.pow k hxy)))
    hrun hS0 hb a hD

/-! ### Squares: `n = 3 * v ^ 2 + 1` with `v ≡ ±1 (mod 6)` and `1 < v ≤ 640000000000`

Two searches of the kind above, one for `v = 6 * w + 1` and one for `v = 6 * w + 5`; the index
is `w`.  The first leaves out `w = 0`, which is `n = 4`. -/

theorem sq_family_even (w e : ℕ) (he : e % 2 = 1) : (3 * (6 * w + e) ^ 2 + 1) % 2 = 0 := by
  have h1 : (6 * w + e) % 2 = 1 := by omega
  have h2 : (6 * w + e) ^ 2 % 2 = 1 := by rw [Nat.pow_mod, h1]
  omega

/-- Squares, `v = 6 * w + 1`. -/
def sqA : Cfg where
  k := 2
  f := fun w => 3 * (6 * w + 1) ^ 2 + 1
  flat := [5, 61]
  nested := [43]
  groups := [[7, 29, 47, 113], [71, 127, 223], [89, 131, 151], [23, 173, 317], [53, 149, 193], [19, 229, 347],
    [17, 83, 107], [73, 103, 239], [331, 367], [509, 643], [419, 491], [409, 521], [443, 503],
    [281, 431], [167, 383], [277, 569], [211, 271], [163, 191], [181, 241], [257, 263], [79, 461],
    [199, 457], [109, 401]]
  I := 106666666667
  S0 := 1

theorem sqA_Md : sqA.Md = 305 := by decide +kernel

theorem sqA_side : sqA.side = true := by decide +kernel

theorem sqA_prime : ∀ q ∈ sqA.primes, q.Prime := by
  norm_num [Cfg.primes, sqA]

theorem sqA_s0 : sqA.seg 0 45 = true := by decide +kernel
theorem sqA_s1 : sqA.seg 45 43 = true := by decide +kernel
theorem sqA_s2 : sqA.seg 88 30 = true := by decide +kernel
theorem sqA_s3 : sqA.seg 118 45 = true := by decide +kernel
theorem sqA_s4 : sqA.seg 163 46 = true := by decide +kernel
theorem sqA_s5 : sqA.seg 209 19 = true := by decide +kernel
theorem sqA_s6 : sqA.seg 228 40 = true := by decide +kernel
theorem sqA_s7 : sqA.seg 268 21 = true := by decide +kernel
theorem sqA_s8 : sqA.seg 289 16 = true := by decide +kernel

theorem sqA_run : ∀ ρ, ρ < sqA.Md → sqA.top ρ = true := by
  rw [sqA_Md]
  have h0 := Cfg.seg_first sqA_s0
  have h1 := Cfg.seg_step h0 sqA_s1
  have h2 := Cfg.seg_step h1 sqA_s2
  have h3 := Cfg.seg_step h2 sqA_s3
  have h4 := Cfg.seg_step h3 sqA_s4
  have h5 := Cfg.seg_step h4 sqA_s5
  have h6 := Cfg.seg_step h5 sqA_s6
  have h7 := Cfg.seg_step h6 sqA_s7
  have h8 := Cfg.seg_step h7 sqA_s8
  exact h8

/-- Squares, `v = 6 * w + 5`. -/
def sqB : Cfg where
  k := 2
  f := fun w => 3 * (6 * w + 5) ^ 2 + 1
  flat := [5, 61]
  nested := [43]
  groups := [[7, 29, 47, 113], [71, 127, 223], [89, 131, 151], [23, 173, 317], [53, 149, 193], [19, 229, 347],
    [17, 83, 107], [73, 103, 239], [331, 367], [509, 643], [419, 491], [409, 521], [443, 503],
    [281, 431], [167, 383], [277, 569], [211, 271], [163, 191], [181, 241], [257, 263], [79, 461],
    [199, 457], [109, 401]]
  I := 106666666666
  S0 := 0

theorem sqB_Md : sqB.Md = 305 := by decide +kernel

theorem sqB_side : sqB.side = true := by decide +kernel

theorem sqB_prime : ∀ q ∈ sqB.primes, q.Prime := by
  norm_num [Cfg.primes, sqB]

theorem sqB_s0 : sqB.seg 0 24 = true := by decide +kernel
theorem sqB_s1 : sqB.seg 24 40 = true := by decide +kernel
theorem sqB_s2 : sqB.seg 64 21 = true := by decide +kernel
theorem sqB_s3 : sqB.seg 85 36 = true := by decide +kernel
theorem sqB_s4 : sqB.seg 121 34 = true := by decide +kernel
theorem sqB_s5 : sqB.seg 155 46 = true := by decide +kernel
theorem sqB_s6 : sqB.seg 201 48 = true := by decide +kernel
theorem sqB_s7 : sqB.seg 249 31 = true := by decide +kernel
theorem sqB_s8 : sqB.seg 280 25 = true := by decide +kernel

theorem sqB_run : ∀ ρ, ρ < sqB.Md → sqB.top ρ = true := by
  rw [sqB_Md]
  have h0 := Cfg.seg_first sqB_s0
  have h1 := Cfg.seg_step h0 sqB_s1
  have h2 := Cfg.seg_step h1 sqB_s2
  have h3 := Cfg.seg_step h2 sqB_s3
  have h4 := Cfg.seg_step h3 sqB_s4
  have h5 := Cfg.seg_step h4 sqB_s5
  have h6 := Cfg.seg_step h5 sqB_s6
  have h7 := Cfg.seg_step h6 sqB_s7
  have h8 := Cfg.seg_step h7 sqB_s8
  exact h8

/-- **The square search up to `v = 640000000000`, checked by Lean.**  It covers
`n = 3 * v ^ 2 + 1 ≤ 2 ^ 80`. -/
theorem squareSearch_lean : SquareSearch 640000000000 := by
  intro v a hv1 hvV hv6
  rcases hv6 with h1 | h5
  · have hv : 6 * (v / 6) + 1 = v := by omega
    have key := Cfg.sound sqA sqA_prime (Cfg.mod_of_side sqA_side)
      (fun q _ i => par_of_even (sq_family_even i 1 rfl))
      (fun q x y hxy => ((((Nat.ModEq.mul_left 6 hxy).add_right 1).pow 2).mul_left 3).add_right 1)
      sqA_run (i := v / 6) (by show 1 ≤ v / 6; omega) (by show v / 6 < 106666666667; omega) a
    have key' : numDerangements (3 * (6 * (v / 6) + 1) ^ 2 + 1) ≠ a ^ 2 := key
    rwa [hv] at key'
  · have hv : 6 * (v / 6) + 5 = v := by omega
    have key := Cfg.sound sqB sqB_prime (Cfg.mod_of_side sqB_side)
      (fun q _ i => par_of_even (sq_family_even i 5 rfl))
      (fun q x y hxy => ((((Nat.ModEq.mul_left 6 hxy).add_right 5).pow 2).mul_left 3).add_right 1)
      sqB_run (i := v / 6) (by show 0 ≤ v / 6; omega) (by show v / 6 < 106666666666; omega) a
    have key' : numDerangements (3 * (6 * (v / 6) + 5) ^ 2 + 1) ≠ a ^ 2 := key
    rwa [hv] at key'


/-! ### Odd prime exponents `k ≤ 79`: `n = 3 ^ r * 11 ^ s * b ^ k + 1 ≤ 2 ^ 80`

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

def F3 : List ℕ := [79]

def G3 : List (List ℕ) := [[19, 97, 109], [211, 397], [31, 43, 181], [271, 337], [199, 229], [283,
  331], [241, 313], [73, 151], [307, 379], [277, 349], [157, 163], [103, 193], [139, 367], [61,
  373], [127, 223], [67]]

theorem FG3_prime : ∀ q ∈ F3 ++ G3.flatten, q.Prime := by
  norm_num [F3, G3]

theorem FG3_mod : ∀ q ∈ F3 ++ G3.flatten, (q - 1) % 3 = 0 := by decide +kernel

theorem fam3 : famAll 3 F3 G3 106528682 = true := by decide +kernel

def F5 : List ℕ := [61]

def G5 : List (List ℕ) := [[31], [41], [71], [101], [131], [151], [181], [191], [211], [241],
  [251], [271], [281], [311], [331], [401], [421], [431]]

theorem FG5_prime : ∀ q ∈ F5 ++ G5.flatten, q.Prime := by
  norm_num [F5, G5]

theorem FG5_mod : ∀ q ∈ F5 ++ G5.flatten, (q - 1) % 5 = 0 := by decide +kernel

theorem fam5 : famAll 5 F5 G5 65537 = true := by decide +kernel

def F7 : List ℕ := [281]

def G7 : List (List ℕ) := [[29], [43], [71], [113], [127], [197], [211], [239], [337], [379],
  [421], [449], [463]]

theorem FG7_prime : ∀ q ∈ F7 ++ G7.flatten, q.Prime := by
  norm_num [F7, G7]

theorem FG7_mod : ∀ q ∈ F7 ++ G7.flatten, (q - 1) % 7 = 0 := by decide +kernel

theorem fam7 : famAll 7 F7 G7 2757 = true := by decide +kernel

def W11 : List ℕ := [23, 67, 89, 199, 331]

theorem W11_prime : ∀ q ∈ W11, q.Prime := by
  norm_num [W11]

theorem fam11 : famLoop 11 W11 1208925819614629174706176 154 = true := by decide +kernel

def W13 : List ℕ := [53, 79, 131, 157, 313]

theorem W13_prime : ∀ q ∈ W13, q.Prime := by
  norm_num [W13]

theorem fam13 : famLoop 13 W13 1208925819614629174706176 71 = true := by decide +kernel

def W17 : List ℕ := [103, 137, 239, 307]

theorem W17_prime : ∀ q ∈ W17, q.Prime := by
  norm_num [W17]

theorem fam17 : famLoop 17 W17 1208925819614629174706176 26 = true := by decide +kernel

def W19 : List ℕ := [191, 229, 419]

theorem W19_prime : ∀ q ∈ W19, q.Prime := by
  norm_num [W19]

theorem fam19 : famLoop 19 W19 1208925819614629174706176 18 = true := by decide +kernel

def W23 : List ℕ := [47, 139, 277]

theorem W23_prime : ∀ q ∈ W23, q.Prime := by
  norm_num [W23]

theorem fam23 : famLoop 23 W23 1208925819614629174706176 11 = true := by decide +kernel

def W29 : List ℕ := [59, 233, 349]

theorem W29_prime : ∀ q ∈ W29, q.Prime := by
  norm_num [W29]

theorem fam29 : famLoop 29 W29 1208925819614629174706176 6 = true := by decide +kernel

def W31 : List ℕ := [311, 373]

theorem W31_prime : ∀ q ∈ W31, q.Prime := by
  norm_num [W31]

theorem fam31 : famLoop 31 W31 1208925819614629174706176 5 = true := by decide +kernel

def W37 : List ℕ := [149, 223, 593, 1259]

theorem W37_prime : ∀ q ∈ W37, q.Prime := by
  norm_num [W37]

theorem fam37 : famLoop 37 W37 1208925819614629174706176 4 = true := by decide +kernel

def W41 : List ℕ := [83, 739, 821]

theorem W41_prime : ∀ q ∈ W41, q.Prime := by
  norm_num [W41]

theorem fam41 : famLoop 41 W41 1208925819614629174706176 3 = true := by decide +kernel

def W43 : List ℕ := [173, 431, 947]

theorem W43_prime : ∀ q ∈ W43, q.Prime := by
  norm_num [W43]

theorem fam43 : famLoop 43 W43 1208925819614629174706176 3 = true := by decide +kernel

def W47 : List ℕ := [283, 659, 941]

theorem W47_prime : ∀ q ∈ W47, q.Prime := by
  norm_num [W47]

theorem fam47 : famLoop 47 W47 1208925819614629174706176 3 = true := by decide +kernel

def W53 : List ℕ := [107, 743, 1061]

theorem W53_prime : ∀ q ∈ W53, q.Prime := by
  norm_num [W53]

theorem fam53 : famLoop 53 W53 1208925819614629174706176 2 = true := by decide +kernel

def W59 : List ℕ := [709, 827, 1063]

theorem W59_prime : ∀ q ∈ W59, q.Prime := by
  norm_num [W59]

theorem fam59 : famLoop 59 W59 1208925819614629174706176 2 = true := by decide +kernel

def W61 : List ℕ := [367, 733]

theorem W61_prime : ∀ q ∈ W61, q.Prime := by
  norm_num [W61]

theorem fam61 : famLoop 61 W61 1208925819614629174706176 2 = true := by decide +kernel

def W67 : List ℕ := [269, 1609, 1877]

theorem W67_prime : ∀ q ∈ W67, q.Prime := by
  norm_num [W67]

theorem fam67 : famLoop 67 W67 1208925819614629174706176 2 = true := by decide +kernel

def W71 : List ℕ := [569, 853]

theorem W71_prime : ∀ q ∈ W71, q.Prime := by
  norm_num [W71]

theorem fam71 : famLoop 71 W71 1208925819614629174706176 2 = true := by decide +kernel

def W73 : List ℕ := [293, 439]

theorem W73_prime : ∀ q ∈ W73, q.Prime := by
  norm_num [W73]

theorem fam73 : famLoop 73 W73 1208925819614629174706176 2 = true := by decide +kernel

def W79 : List ℕ := [317, 1423, 2213]

theorem W79_prime : ∀ q ∈ W79, q.Prime := by
  norm_num [W79]

theorem fam79 : famLoop 79 W79 1208925819614629174706176 2 = true := by decide +kernel

/-- **The search for odd prime exponents `k ≤ 79` up to `2 ^ 80`, checked by Lean.** -/
theorem oddSearch_lean {k r s b a : ℕ} (hk : k.Prime) (hk2 : k ≠ 2) (hk79 : k ≤ 79) (hr : r < k)
    (hs : s < k) (hX : 3 ^ r * 11 ^ s * b ^ k + 1 ≤ 2 ^ 80)
    (hD : numDerangements (3 ^ r * 11 ^ s * b ^ k + 1) = a ^ k) :
    3 ^ r * 11 ^ s * b ^ k + 1 ≤ 4 := by
  have hX' : 3 ^ r * 11 ^ s * b ^ k + 1 ≤ 1208925819614629174706176 := le_trans hX (by norm_num)
  have hk1 := hk.two_le
  interval_cases k
  · exact absurd rfl hk2
  · exact famAll_sound (by norm_num) (by norm_num) FG3_prime FG3_mod (by norm_num)
      fam3 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact famAll_sound (by norm_num) (by norm_num) FG5_prime FG5_mod (by norm_num)
      fam5 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact famAll_sound (by norm_num) (by norm_num) FG7_prime FG7_mod (by norm_num)
      fam7 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W11_prime (by norm_num) fam11 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W13_prime (by norm_num) fam13 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W17_prime (by norm_num) fam17 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W19_prime (by norm_num) fam19 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W23_prime (by norm_num) fam23 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W29_prime (by norm_num) fam29 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W31_prime (by norm_num) fam31 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W37_prime (by norm_num) fam37 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W41_prime (by norm_num) fam41 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W43_prime (by norm_num) fam43 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W47_prime (by norm_num) fam47 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W53_prime (by norm_num) fam53 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W59_prime (by norm_num) fam59 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W61_prime (by norm_num) fam61 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W67_prime (by norm_num) fam67 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W71_prime (by norm_num) fam71 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W73_prime (by norm_num) fam73 hr hs hX' hD
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact famLoop_sound W79_prime (by norm_num) fam79 hr hs hX' hD


/-- The test does not exclude the two perfect powers `D(4) = 3 ^ 2` and `D(2) = 1 ^ 3`. -/
example : exclAny 2 [5, 7, 13, 17, 19, 23, 29, 31] 4 = false ∧
    exclAny 3 [7, 13, 19, 31, 37, 43] 2 = false := by decide +kernel

/-! ## All `n ≤ 2 ^ 40 + 1`, for the exponents with a prime factor `≤ 37`

The same search on blocks, now over all indices `n` and not only over the families: for squares
`n = 8 * i + 4` and `n = 8 * i + 6` (`mod_eight_of_sq`), for an odd prime `k ≤ 37` all `n`.
Nothing is assumed about the primes `p ∣ 1! + ⋯ + (p-1)!`. -/

/-- Squares, `n = 8 * i + 4`; left out is `i = 0`, which is `n = 4`. -/
def allA : Cfg where
  k := 2
  f := fun i => 8 * i + 4
  flat := [7, 61]
  nested := [23]
  groups := [[19, 43, 53, 71], [59, 113, 127], [17, 37, 47, 79], [13, 29, 83, 107], [73, 151, 223], [89, 131,
    193], [31, 149, 181], [97, 137, 139], [5, 103, 229], [397, 463], [283, 431], [257, 367], [293,
    383], [163, 331], [277, 419], [197, 503], [191, 461], [173, 241], [199, 211], [239, 251],
    [271, 307], [233, 317], [421]]
  I := 137438953472
  S0 := 1

theorem allA_Md : allA.Md = 427 := by decide +kernel

theorem allA_side : allA.side = true := by decide +kernel

theorem allA_prime : ∀ q ∈ allA.primes, q.Prime := by
  norm_num [Cfg.primes, allA]

theorem allA_s0 : allA.seg 0 32 = true := by decide +kernel
theorem allA_s1 : allA.seg 32 36 = true := by decide +kernel
theorem allA_s2 : allA.seg 68 49 = true := by decide +kernel
theorem allA_s3 : allA.seg 117 35 = true := by decide +kernel
theorem allA_s4 : allA.seg 152 51 = true := by decide +kernel
theorem allA_s5 : allA.seg 203 47 = true := by decide +kernel
theorem allA_s6 : allA.seg 250 47 = true := by decide +kernel
theorem allA_s7 : allA.seg 297 36 = true := by decide +kernel
theorem allA_s8 : allA.seg 333 48 = true := by decide +kernel
theorem allA_s9 : allA.seg 381 46 = true := by decide +kernel

theorem allA_run : ∀ ρ, ρ < allA.Md → allA.top ρ = true := by
  rw [allA_Md]
  have h0 := Cfg.seg_first allA_s0
  have h1 := Cfg.seg_step h0 allA_s1
  have h2 := Cfg.seg_step h1 allA_s2
  have h3 := Cfg.seg_step h2 allA_s3
  have h4 := Cfg.seg_step h3 allA_s4
  have h5 := Cfg.seg_step h4 allA_s5
  have h6 := Cfg.seg_step h5 allA_s6
  have h7 := Cfg.seg_step h6 allA_s7
  have h8 := Cfg.seg_step h7 allA_s8
  have h9 := Cfg.seg_step h8 allA_s9
  exact h9

/-- Squares, `n = 8 * i + 6`. -/
def allB : Cfg where
  k := 2
  f := fun i => 8 * i + 6
  flat := [7, 61]
  nested := [23]
  groups := [[19, 43, 53, 71], [59, 113, 127], [17, 37, 47, 79], [13, 29, 83, 107], [73, 151, 223], [89, 131,
    193], [31, 149, 181], [97, 137, 139], [5, 103, 229], [397, 463], [283, 431], [257, 367], [293,
    383], [163, 331], [277, 419], [197, 503], [191, 461], [173, 241], [199, 211], [239, 251],
    [271, 307], [233, 317], [421]]
  I := 137438953472
  S0 := 0

theorem allB_Md : allB.Md = 427 := by decide +kernel

theorem allB_side : allB.side = true := by decide +kernel

theorem allB_prime : ∀ q ∈ allB.primes, q.Prime := by
  norm_num [Cfg.primes, allB]

theorem allB_s0 : allB.seg 0 45 = true := by decide +kernel
theorem allB_s1 : allB.seg 45 51 = true := by decide +kernel
theorem allB_s2 : allB.seg 96 47 = true := by decide +kernel
theorem allB_s3 : allB.seg 143 47 = true := by decide +kernel
theorem allB_s4 : allB.seg 190 36 = true := by decide +kernel
theorem allB_s5 : allB.seg 226 48 = true := by decide +kernel
theorem allB_s6 : allB.seg 274 51 = true := by decide +kernel
theorem allB_s7 : allB.seg 325 51 = true := by decide +kernel
theorem allB_s8 : allB.seg 376 24 = true := by decide +kernel
theorem allB_s9 : allB.seg 400 27 = true := by decide +kernel

theorem allB_run : ∀ ρ, ρ < allB.Md → allB.top ρ = true := by
  rw [allB_Md]
  have h0 := Cfg.seg_first allB_s0
  have h1 := Cfg.seg_step h0 allB_s1
  have h2 := Cfg.seg_step h1 allB_s2
  have h3 := Cfg.seg_step h2 allB_s3
  have h4 := Cfg.seg_step h3 allB_s4
  have h5 := Cfg.seg_step h4 allB_s5
  have h6 := Cfg.seg_step h5 allB_s6
  have h7 := Cfg.seg_step h6 allB_s7
  have h8 := Cfg.seg_step h7 allB_s8
  have h9 := Cfg.seg_step h8 allB_s9
  exact h9

/-- **`D(n)` is not a square for `4 < n ≤ 2 ^ 40 + 1`.**  No hypothesis. -/
theorem not_sq_le_two_pow_forty {n a : ℕ} (hn : 4 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 2 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  rcases Nat.even_or_odd n with he | ho
  · intro h
    rcases mod_eight_of_sq (by omega) he h with h8 | h8
    · have hv : 8 * (n / 8) + 4 = n := by omega
      have key := Cfg.sound allA allA_prime (Cfg.mod_of_side allA_side)
        (fun q _ i => par_of_even (by show (8 * i + 4) % 2 = 0; omega))
        (fun q x y hxy => Nat.ModEq.add_right 4 (Nat.ModEq.mul_left 8 hxy))
        allA_run (i := n / 8) (by show 1 ≤ n / 8; omega) (by show n / 8 < 137438953472; omega) a
      have key' : numDerangements (8 * (n / 8) + 4) ≠ a ^ 2 := key
      rw [hv] at key'
      exact key' h
    · have hv : 8 * (n / 8) + 6 = n := by omega
      have key := Cfg.sound allB allB_prime (Cfg.mod_of_side allB_side)
        (fun q _ i => par_of_even (by show (8 * i + 6) % 2 = 0; omega))
        (fun q x y hxy => Nat.ModEq.add_right 6 (Nat.ModEq.mul_left 8 hxy))
        allB_run (i := n / 8) (by show 0 ≤ n / 8; omega) (by show n / 8 < 137438953472; omega) a
      have key' : numDerangements (8 * (n / 8) + 6) ≠ a ^ 2 := key
      rw [hv] at key'
      exact key' h
  · exact not_sq_of_odd (by omega) ho

/-- Exponent 3, all `n`; left out are `n = 0, 1, 2`. -/
def all3 : Cfg where
  k := 3
  f := fun i => i
  flat := [19, 61]
  nested := [43, 7]
  groups := [[31, 73, 181], [13, 79, 271], [541, 613], [283, 337], [499, 571], [109, 229], [211, 397], [151,
    193], [97, 163], [367, 619], [241, 421], [379, 457], [331, 349], [103, 409], [199, 313], [67,
    127], [139, 157], [607]]
  I := 1099511627778
  S0 := 3

theorem all3_Md : all3.Md = 1159 := by decide +kernel

theorem all3_side : all3.side = true := by decide +kernel

theorem all3_prime : ∀ q ∈ all3.primes, q.Prime := by
  norm_num [Cfg.primes, all3]

theorem all3_s0 : all3.seg 0 63 = true := by decide +kernel
theorem all3_s1 : all3.seg 63 87 = true := by decide +kernel
theorem all3_s2 : all3.seg 150 66 = true := by decide +kernel
theorem all3_s3 : all3.seg 216 56 = true := by decide +kernel
theorem all3_s4 : all3.seg 272 53 = true := by decide +kernel
theorem all3_s5 : all3.seg 325 43 = true := by decide +kernel
theorem all3_s6 : all3.seg 368 52 = true := by decide +kernel
theorem all3_s7 : all3.seg 420 68 = true := by decide +kernel
theorem all3_s8 : all3.seg 488 63 = true := by decide +kernel
theorem all3_s9 : all3.seg 551 77 = true := by decide +kernel
theorem all3_s10 : all3.seg 628 100 = true := by decide +kernel
theorem all3_s11 : all3.seg 728 72 = true := by decide +kernel
theorem all3_s12 : all3.seg 800 74 = true := by decide +kernel
theorem all3_s13 : all3.seg 874 74 = true := by decide +kernel
theorem all3_s14 : all3.seg 948 78 = true := by decide +kernel
theorem all3_s15 : all3.seg 1026 44 = true := by decide +kernel
theorem all3_s16 : all3.seg 1070 89 = true := by decide +kernel

theorem all3_run : ∀ ρ, ρ < all3.Md → all3.top ρ = true := by
  rw [all3_Md]
  have h0 := Cfg.seg_first all3_s0
  have h1 := Cfg.seg_step h0 all3_s1
  have h2 := Cfg.seg_step h1 all3_s2
  have h3 := Cfg.seg_step h2 all3_s3
  have h4 := Cfg.seg_step h3 all3_s4
  have h5 := Cfg.seg_step h4 all3_s5
  have h6 := Cfg.seg_step h5 all3_s6
  have h7 := Cfg.seg_step h6 all3_s7
  have h8 := Cfg.seg_step h7 all3_s8
  have h9 := Cfg.seg_step h8 all3_s9
  have h10 := Cfg.seg_step h9 all3_s10
  have h11 := Cfg.seg_step h10 all3_s11
  have h12 := Cfg.seg_step h11 all3_s12
  have h13 := Cfg.seg_step h12 all3_s13
  have h14 := Cfg.seg_step h13 all3_s14
  have h15 := Cfg.seg_step h14 all3_s15
  have h16 := Cfg.seg_step h15 all3_s16
  exact h16

theorem all3_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 3 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all3 all3_prime (Cfg.mod_of_side all3_side)
    (fun q hq i => par_of_odd_exponent (k := 3) (by norm_num) (by norm_num) (all3_prime q hq)
      (Cfg.mod_of_side all3_side q hq))
    (fun q x y hxy => hxy) all3_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- Exponent 5, all `n`; left out are `n = 0, 1, 2`. -/
def all5 : Cfg where
  k := 5
  f := fun i => i
  flat := [181]
  nested := [61, 31]
  groups := [[401, 541], [691, 1061], [71, 251], [281, 331], [461, 521], [491, 751], [131, 241], [421, 571],
    [101, 271], [151, 191], [211, 311], [971], [991]]
  I := 1099511627778
  S0 := 3

theorem all5_Md : all5.Md = 181 := by decide +kernel

theorem all5_side : all5.side = true := by decide +kernel

theorem all5_prime : ∀ q ∈ all5.primes, q.Prime := by
  norm_num [Cfg.primes, all5]

theorem all5_s0 : all5.seg 0 31 = true := by decide +kernel
theorem all5_s1 : all5.seg 31 27 = true := by decide +kernel
theorem all5_s2 : all5.seg 58 34 = true := by decide +kernel
theorem all5_s3 : all5.seg 92 51 = true := by decide +kernel
theorem all5_s4 : all5.seg 143 38 = true := by decide +kernel

theorem all5_run : ∀ ρ, ρ < all5.Md → all5.top ρ = true := by
  rw [all5_Md]
  have h0 := Cfg.seg_first all5_s0
  have h1 := Cfg.seg_step h0 all5_s1
  have h2 := Cfg.seg_step h1 all5_s2
  have h3 := Cfg.seg_step h2 all5_s3
  have h4 := Cfg.seg_step h3 all5_s4
  exact h4

theorem all5_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 5 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all5 all5_prime (Cfg.mod_of_side all5_side)
    (fun q hq i => par_of_odd_exponent (k := 5) (by norm_num) (by norm_num) (all5_prime q hq)
      (Cfg.mod_of_side all5_side q hq))
    (fun q x y hxy => hxy) all5_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- Exponent 7, all `n`; left out are `n = 0, 1, 2`. -/
def all7 : Cfg where
  k := 7
  f := fun i => i
  flat := [113]
  nested := [71, 29]
  groups := [[43, 127, 197], [743, 757], [617, 1009], [421, 659], [673, 1289], [379, 701], [337, 449], [281,
    463], [211, 239]]
  I := 1099511627778
  S0 := 3

theorem all7_Md : all7.Md = 113 := by decide +kernel

theorem all7_side : all7.side = true := by decide +kernel

theorem all7_prime : ∀ q ∈ all7.primes, q.Prime := by
  norm_num [Cfg.primes, all7]

theorem all7_s0 : all7.seg 0 68 = true := by decide +kernel
theorem all7_s1 : all7.seg 68 45 = true := by decide +kernel

theorem all7_run : ∀ ρ, ρ < all7.Md → all7.top ρ = true := by
  rw [all7_Md]
  have h0 := Cfg.seg_first all7_s0
  have h1 := Cfg.seg_step h0 all7_s1
  exact h1

theorem all7_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 7 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all7 all7_prime (Cfg.mod_of_side all7_side)
    (fun q hq i => par_of_odd_exponent (k := 7) (by norm_num) (by norm_num) (all7_prime q hq)
      (Cfg.mod_of_side all7_side q hq))
    (fun q x y hxy => hxy) all7_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- Exponent 11, all `n`; left out are `n = 0, 1, 2`. -/
def all11 : Cfg where
  k := 11
  f := fun i => i
  flat := [199]
  nested := [67, 23]
  groups := [[727, 881], [463, 617], [397, 419], [353, 683], [89, 331], [1277], [1783], [1453], [1321],
    [1013], [991]]
  I := 1099511627778
  S0 := 3

theorem all11_Md : all11.Md = 199 := by decide +kernel

theorem all11_side : all11.side = true := by decide +kernel

theorem all11_prime : ∀ q ∈ all11.primes, q.Prime := by
  norm_num [Cfg.primes, all11]

theorem all11_s0 : all11.seg 0 199 = true := by decide +kernel

theorem all11_run : ∀ ρ, ρ < all11.Md → all11.top ρ = true := by
  rw [all11_Md]
  have h0 := Cfg.seg_first all11_s0
  exact h0

theorem all11_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 11 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all11 all11_prime (Cfg.mod_of_side all11_side)
    (fun q hq i => par_of_odd_exponent (k := 11) (by norm_num) (by norm_num) (all11_prime q hq)
      (Cfg.mod_of_side all11_side q hq))
    (fun q x y hxy => hxy) all11_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- Exponent 13, all `n`; left out are `n = 0, 1, 2`. -/
def all13 : Cfg where
  k := 13
  f := fun i => i
  flat := [131]
  nested := [547]
  groups := [[53, 79, 157], [937, 1171], [1223, 1327], [599, 1483], [677, 859], [313, 443], [521, 911]]
  I := 1099511627778
  S0 := 3

theorem all13_Md : all13.Md = 131 := by decide +kernel

theorem all13_side : all13.side = true := by decide +kernel

theorem all13_prime : ∀ q ∈ all13.primes, q.Prime := by
  norm_num [Cfg.primes, all13]

theorem all13_s0 : all13.seg 0 76 = true := by decide +kernel
theorem all13_s1 : all13.seg 76 55 = true := by decide +kernel

theorem all13_run : ∀ ρ, ρ < all13.Md → all13.top ρ = true := by
  rw [all13_Md]
  have h0 := Cfg.seg_first all13_s0
  have h1 := Cfg.seg_step h0 all13_s1
  exact h1

theorem all13_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 13 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all13 all13_prime (Cfg.mod_of_side all13_side)
    (fun q hq i => par_of_odd_exponent (k := 13) (by norm_num) (by norm_num) (all13_prime q hq)
      (Cfg.mod_of_side all13_side q hq))
    (fun q x y hxy => hxy) all13_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- Exponent 17, all `n`; left out are `n = 0, 1, 2`. -/
def all17 : Cfg where
  k := 17
  f := fun i => i
  flat := [307]
  nested := [239]
  groups := [[1123, 1429], [1259, 1667], [919, 1871], [443, 953], [137, 409], [647, 1021], [103, 613]]
  I := 1099511627778
  S0 := 3

theorem all17_Md : all17.Md = 307 := by decide +kernel

theorem all17_side : all17.side = true := by decide +kernel

theorem all17_prime : ∀ q ∈ all17.primes, q.Prime := by
  norm_num [Cfg.primes, all17]

theorem all17_s0 : all17.seg 0 307 = true := by decide +kernel

theorem all17_run : ∀ ρ, ρ < all17.Md → all17.top ρ = true := by
  rw [all17_Md]
  have h0 := Cfg.seg_first all17_s0
  exact h0

theorem all17_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 17 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all17 all17_prime (Cfg.mod_of_side all17_side)
    (fun q hq i => par_of_odd_exponent (k := 17) (by norm_num) (by norm_num) (all17_prime q hq)
      (Cfg.mod_of_side all17_side q hq))
    (fun q x y hxy => hxy) all17_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- Exponent 19, all `n`; left out are `n = 0, 1, 2`. -/
def all19 : Cfg where
  k := 19
  f := fun i => i
  flat := [457]
  nested := [419]
  groups := [[647, 1483], [1103, 1217], [571, 761], [191, 229], [2699], [1787], [2053], [1597], [1559]]
  I := 1099511627778
  S0 := 3

theorem all19_Md : all19.Md = 457 := by decide +kernel

theorem all19_side : all19.side = true := by decide +kernel

theorem all19_prime : ∀ q ∈ all19.primes, q.Prime := by
  norm_num [Cfg.primes, all19]

theorem all19_s0 : all19.seg 0 457 = true := by decide +kernel

theorem all19_run : ∀ ρ, ρ < all19.Md → all19.top ρ = true := by
  rw [all19_Md]
  have h0 := Cfg.seg_first all19_s0
  exact h0

theorem all19_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 19 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all19 all19_prime (Cfg.mod_of_side all19_side)
    (fun q hq i => par_of_odd_exponent (k := 19) (by norm_num) (by norm_num) (all19_prime q hq)
      (Cfg.mod_of_side all19_side q hq))
    (fun q x y hxy => hxy) all19_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- Exponent 23, all `n`; left out are `n = 0, 1, 2`. -/
def all23 : Cfg where
  k := 23
  f := fun i => i
  flat := [461]
  nested := [139]
  groups := [[691, 1151], [829, 1427], [599, 967], [1013, 1289], [47, 277], [3083], [1979]]
  I := 1099511627778
  S0 := 3

theorem all23_Md : all23.Md = 461 := by decide +kernel

theorem all23_side : all23.side = true := by decide +kernel

theorem all23_prime : ∀ q ∈ all23.primes, q.Prime := by
  norm_num [Cfg.primes, all23]

theorem all23_s0 : all23.seg 0 461 = true := by decide +kernel

theorem all23_run : ∀ ρ, ρ < all23.Md → all23.top ρ = true := by
  rw [all23_Md]
  have h0 := Cfg.seg_first all23_s0
  exact h0

theorem all23_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 23 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all23 all23_prime (Cfg.mod_of_side all23_side)
    (fun q hq i => par_of_odd_exponent (k := 23) (by norm_num) (by norm_num) (all23_prime q hq)
      (Cfg.mod_of_side all23_side q hq))
    (fun q x y hxy => hxy) all23_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- Exponent 29, all `n`; left out are `n = 0, 1, 2`. -/
def all29 : Cfg where
  k := 29
  f := fun i => i
  flat := [523]
  nested := [233]
  groups := [[1277, 1567], [1103, 1451], [929, 2089], [59, 349], [3191], [1973], [1741]]
  I := 1099511627778
  S0 := 3

theorem all29_Md : all29.Md = 523 := by decide +kernel

theorem all29_side : all29.side = true := by decide +kernel

theorem all29_prime : ∀ q ∈ all29.primes, q.Prime := by
  norm_num [Cfg.primes, all29]

theorem all29_s0 : all29.seg 0 523 = true := by decide +kernel

theorem all29_run : ∀ ρ, ρ < all29.Md → all29.top ρ = true := by
  rw [all29_Md]
  have h0 := Cfg.seg_first all29_s0
  exact h0

theorem all29_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 29 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all29 all29_prime (Cfg.mod_of_side all29_side)
    (fun q hq i => par_of_odd_exponent (k := 29) (by norm_num) (by norm_num) (all29_prime q hq)
      (Cfg.mod_of_side all29_side q hq))
    (fun q x y hxy => hxy) all29_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- Exponent 31, all `n`; left out are `n = 0, 1, 2`. -/
def all31 : Cfg where
  k := 31
  f := fun i => i
  flat := [311]
  nested := [373]
  groups := [[1427, 1613], [1117, 1303], [683, 1489], [3907], [2729], [2791], [2357], [1861]]
  I := 1099511627778
  S0 := 3

theorem all31_Md : all31.Md = 311 := by decide +kernel

theorem all31_side : all31.side = true := by decide +kernel

theorem all31_prime : ∀ q ∈ all31.primes, q.Prime := by
  norm_num [Cfg.primes, all31]

theorem all31_s0 : all31.seg 0 311 = true := by decide +kernel

theorem all31_run : ∀ ρ, ρ < all31.Md → all31.top ρ = true := by
  rw [all31_Md]
  have h0 := Cfg.seg_first all31_s0
  exact h0

theorem all31_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 31 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all31 all31_prime (Cfg.mod_of_side all31_side)
    (fun q hq i => par_of_odd_exponent (k := 31) (by norm_num) (by norm_num) (all31_prime q hq)
      (Cfg.mod_of_side all31_side q hq))
    (fun q x y hxy => hxy) all31_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- Exponent 37, all `n`; left out are `n = 0, 1, 2`. -/
def all37 : Cfg where
  k := 37
  f := fun i => i
  flat := [223]
  nested := [149]
  groups := [[1481, 2221], [1999, 3109], [1777, 3257], [593, 1259], [3331], [2591]]
  I := 1099511627778
  S0 := 3

theorem all37_Md : all37.Md = 223 := by decide +kernel

theorem all37_side : all37.side = true := by decide +kernel

theorem all37_prime : ∀ q ∈ all37.primes, q.Prime := by
  norm_num [Cfg.primes, all37]

theorem all37_s0 : all37.seg 0 223 = true := by decide +kernel

theorem all37_run : ∀ ρ, ρ < all37.Md → all37.top ρ = true := by
  rw [all37_Md]
  have h0 := Cfg.seg_first all37_s0
  exact h0

theorem all37_sound {n a : ℕ} (hn : 2 < n) (hnX : n ≤ 2 ^ 40 + 1) :
    numDerangements n ≠ a ^ 37 := by
  have hX' : n ≤ 1099511627777 := le_trans hnX (by norm_num)
  exact Cfg.sound all37 all37_prime (Cfg.mod_of_side all37_side)
    (fun q hq i => par_of_odd_exponent (k := 37) (by norm_num) (by norm_num) (all37_prime q hq)
      (Cfg.mod_of_side all37_side q hq))
    (fun q x y hxy => hxy) all37_run (i := n) (by show 3 ≤ n; omega)
    (by show n < 1099511627778; omega) a

/-- **`D(n)` is not a `k`-th power for a prime `k ≤ 37` and `4 < n ≤ 2 ^ 40 + 1`.**
No hypothesis. -/
theorem not_prime_pow_le_two_pow_forty {n a k : ℕ} (hk : k.Prime) (hk37 : k ≤ 37) (hn : 4 < n)
    (hnX : n ≤ 2 ^ 40 + 1) : numDerangements n ≠ a ^ k := by
  have hk1 := hk.two_le
  interval_cases k
  · exact not_sq_le_two_pow_forty hn hnX
  · exact all3_sound (by omega) hnX
  · exact absurd hk (by norm_num)
  · exact all5_sound (by omega) hnX
  · exact absurd hk (by norm_num)
  · exact all7_sound (by omega) hnX
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact all11_sound (by omega) hnX
  · exact absurd hk (by norm_num)
  · exact all13_sound (by omega) hnX
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact all17_sound (by omega) hnX
  · exact absurd hk (by norm_num)
  · exact all19_sound (by omega) hnX
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact all23_sound (by omega) hnX
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact all29_sound (by omega) hnX
  · exact absurd hk (by norm_num)
  · exact all31_sound (by omega) hnX
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact absurd hk (by norm_num)
  · exact all37_sound (by omega) hnX


/-! ## Results -/

/-- Assume the table up to `B`: 3 and 11 are the only primes `p ≤ B` with
`p ∣ 1! + ⋯ + (p-1)!`.  If `4 < n ≤ 2 ^ 80` and `D(n) = a ^ k` with `k ≥ 2`, then `n - 1` is
divisible by a prime `p > B` with `p ∣ 1! + ⋯ + (p-1)!`.  The searches that the proof needs are
`squareSearch_lean` and `oddSearch_lean`, both checked by the Lean kernel in this file. -/
theorem perfect_power_requires_large_prime_of_table {B n a k : ℕ} (hB : TableUpTo B)
    (hn : 4 < n) (hnX : n ≤ 2 ^ 80) (hk : 2 ≤ k) (h : numDerangements n = a ^ k) :
    ∃ p : ℕ, p.Prime ∧ B < p ∧ p ∣ n - 1 ∧ DvdFactorialSum p := by
  by_cases h100 : n ≤ 100
  · exact absurd h (small_range hn h100 hk)
  -- pass to a prime exponent `q ∣ k`
  obtain ⟨q, hqp, c, rfl⟩ := Nat.exists_prime_and_dvd (by omega : k ≠ 1)
  have h' : numDerangements n = (a ^ c) ^ q := by rw [h, ← pow_mul, mul_comm]
  by_cases hq2 : q = 2
  · subst hq2
    exact square_requires_large_prime hB squareSearch_lean hn (le_trans hnX (by norm_num)) h'
  by_cases hle : q ≤ 79
  · rcases eq_pow_reduction hB (by omega) hqp.pos h' with hp | ⟨r, s, b, hr, hs, hnb⟩
    · exact hp
    · exfalso
      subst hnb
      have := oddSearch_lean hqp hq2 hle hr hs hnX h'
      omega
  · have hq81 : 81 ≤ q := by
      by_contra hlt
      have h80 : q = 80 := by omega
      rw [h80] at hqp
      norm_num at hqp
    have hpow : 2 ^ 81 ≤ 2 ^ q := Nat.pow_le_pow_right (by decide) hq81
    exact large_exponent_reduction hB (by omega)
      (lt_of_lt_of_le (lt_of_le_of_lt hnX (by norm_num)) hpow) h'

/-- Assume the table up to some `B < 2 ^ 80`: 3 and 11 are the only primes `p ≤ B` with
`p ∣ 1! + ⋯ + (p-1)!`.  Then `D(n)` is not a perfect power for `4 < n ≤ B + 1`. -/
theorem not_perfect_power_of_table {B : ℕ} (hB : TableUpTo B) (hB80 : B < 2 ^ 80) {n a k : ℕ}
    (hn : 4 < n) (hnB : n ≤ B + 1) (hk : 2 ≤ k) : numDerangements n ≠ a ^ k := by
  intro h
  obtain ⟨p, _, hBp, hpd, _⟩ :=
    perfect_power_requires_large_prime_of_table hB hn (by omega) hk h
  have := Nat.le_of_dvd (by omega) hpd
  omega

/-- The same in the form of the conjecture: if `2 < n ≤ B + 1` and `D(n) = a ^ k` with
`k ≥ 2`, then `n = 4`.  (And `D(4) = 3 ^ 2`.) -/
theorem eq_four_of_table {B : ℕ} (hB : TableUpTo B) (hB80 : B < 2 ^ 80) {n a k : ℕ}
    (hn : 2 < n) (hnB : n ≤ B + 1) (hk : 2 ≤ k) (h : numDerangements n = a ^ k) : n = 4 := by
  by_contra hne
  rcases Nat.lt_or_ge 4 n with h4 | h4
  · exact not_perfect_power_of_table hB hB80 h4 hnB hk h
  · have h3 : n = 3 := by omega
    subst h3
    have hD : numDerangements 3 = 2 := by decide
    rw [hD] at h
    rcases Nat.lt_or_ge a 2 with ha | ha
    · interval_cases a
      · rw [zero_pow (by omega)] at h
        omega
      · rw [one_pow] at h
        omega
    · have h4' : 2 ^ 2 ≤ a ^ k :=
        (Nat.pow_le_pow_left ha 2).trans (Nat.pow_le_pow_right (by omega) hk)
      omega

example : numDerangements 4 = 3 ^ 2 := by decide

/-- **Theorem 1.**  No hypothesis: `D(n)` is not a perfect power for
`4 < n ≤ 2 ^ 20 + 1 = 1048577`. -/
theorem not_perfect_power_le_two_pow_twenty {n a k : ℕ} (hn : 4 < n) (hnX : n ≤ 2 ^ 20 + 1)
    (hk : 2 ≤ k) : numDerangements n ≠ a ^ k :=
  not_perfect_power_of_table tableUpTo_two_pow_twenty (by norm_num) hn hnX hk

/-- Theorem 1 in the form of the conjecture: if `2 < n ≤ 2 ^ 20 + 1` and `D(n) = a ^ k` with
`k ≥ 2`, then `n = 4`. -/
theorem eq_four_of_perfect_power_le_two_pow_twenty {n a k : ℕ} (hn : 2 < n)
    (hnX : n ≤ 2 ^ 20 + 1) (hk : 2 ≤ k) (h : numDerangements n = a ^ k) : n = 4 :=
  eq_four_of_table tableUpTo_two_pow_twenty (by norm_num) hn hnX hk h

/-- **Theorem 2.**  Assume only the table: 3 and 11 are the only primes `p ≤ 2 ^ 40` with
`p ∣ 1! + ⋯ + (p-1)!`.  Then `D(n)` is not a perfect power for `4 < n ≤ 2 ^ 40 + 1`. -/
theorem not_perfect_power_le_two_pow_forty (hB : TableUpTo (2 ^ 40)) {n a k : ℕ} (hn : 4 < n)
    (hnX : n ≤ 2 ^ 40 + 1) (hk : 2 ≤ k) : numDerangements n ≠ a ^ k :=
  not_perfect_power_of_table hB (by norm_num) hn hnX hk

/-- Theorem 2 in the form of the conjecture: under the same hypothesis, if `2 < n ≤ 2 ^ 40 + 1`
and `D(n) = a ^ k` with `k ≥ 2`, then `n = 4`. -/
theorem eq_four_of_perfect_power (hB : TableUpTo (2 ^ 40)) {n a k : ℕ} (hn : 2 < n)
    (hnX : n ≤ 2 ^ 40 + 1) (hk : 2 ≤ k) (h : numDerangements n = a ^ k) : n = 4 :=
  eq_four_of_table hB (by norm_num) hn hnX hk h

/-- **Theorem 4.**  No hypothesis: if `4 < n ≤ 2 ^ 80` and `D(n) = a ^ k` with `k ≥ 2`, then
`n - 1` is divisible by a prime `p > 2 ^ 20` with `p ∣ 1! + ⋯ + (p-1)!`.  No such prime is
known. -/
theorem perfect_power_requires_new_prime {n a k : ℕ} (hn : 4 < n) (hnX : n ≤ 2 ^ 80)
    (hk : 2 ≤ k) (h : numDerangements n = a ^ k) :
    ∃ p : ℕ, p.Prime ∧ 2 ^ 20 < p ∧ p ∣ n - 1 ∧ DvdFactorialSum p :=
  perfect_power_requires_large_prime_of_table tableUpTo_two_pow_twenty hn hnX hk h

/-- Theorem 4 with the table up to `2 ^ 40` as the only hypothesis: the prime is above
`2 ^ 40`. -/
theorem perfect_power_requires_prime_above_two_pow_forty (hB : TableUpTo (2 ^ 40)) {n a k : ℕ}
    (hn : 4 < n) (hnX : n ≤ 2 ^ 80) (hk : 2 ≤ k) (h : numDerangements n = a ^ k) :
    ∃ p : ℕ, p.Prime ∧ 2 ^ 40 < p ∧ p ∣ n - 1 ∧ DvdFactorialSum p :=
  perfect_power_requires_large_prime_of_table hB hn hnX hk h

/-- **Theorem 5.**  No hypothesis: for `4 < n ≤ 2 ^ 40 + 1` the number `D(n)` is not a `k`-th
power for any `k` that has a prime factor `q ≤ 37`; so it is not a square, not a cube, and so
on. -/
theorem not_pow_of_small_prime_factor {n a k q : ℕ} (hq : q.Prime) (hq37 : q ≤ 37) (hqk : q ∣ k)
    (hn : 4 < n) (hnX : n ≤ 2 ^ 40 + 1) : numDerangements n ≠ a ^ k := by
  obtain ⟨c, rfl⟩ := hqk
  intro h
  exact not_prime_pow_le_two_pow_forty hq hq37 hn hnX (a := a ^ c) (by rw [h, pow_mul'])

/-! ### Beyond `2 ^ 80`: what a longer search gives

`FamilySearch K X` is the exact statement that the search program `family_sieve.c` tests:
for every prime exponent `k ≤ K` and all `r, s < k`, no index `n = 3 ^ r * 11 ^ s * b ^ k + 1`
with `4 < n ≤ X` gives a `k`-th power.  It is a hypothesis here, like `TableUpTo`.  Up to
`X = 2 ^ 80` it is not needed: there the searches of this file do the same work (Theorem 4). -/

/-- For every prime `k ≤ K` and all `r, s < k`: if `n = 3 ^ r * 11 ^ s * b ^ k + 1 ≤ X` and
`D(n)` is a `k`-th power, then `n ≤ 4`. -/
def FamilySearch (K X : ℕ) : Prop :=
  ∀ k r s b a : ℕ, k.Prime → k ≤ K → r < k → s < k → 3 ^ r * 11 ^ s * b ^ k + 1 ≤ X →
    numDerangements (3 ^ r * 11 ^ s * b ^ k + 1) = a ^ k → 3 ^ r * 11 ^ s * b ^ k + 1 ≤ 4

/-- Assume the table up to `B` and the search for prime exponents up to `K` and indices up to
`X < 2 ^ (K + 1)`.  If `4 < n ≤ X` and `D(n) = a ^ k` with `k ≥ 2`, then `n - 1` is divisible
by a prime `p > B` with `p ∣ 1! + ⋯ + (p-1)!`. -/
theorem perfect_power_requires_large_prime {B K X n a k : ℕ} (hB : TableUpTo B)
    (hC : FamilySearch K X) (hKX : X < 2 ^ (K + 1)) (hn : 4 < n) (hnX : n ≤ X) (hk : 2 ≤ k)
    (h : numDerangements n = a ^ k) :
    ∃ p : ℕ, p.Prime ∧ B < p ∧ p ∣ n - 1 ∧ DvdFactorialSum p := by
  by_cases h100 : n ≤ 100
  · exact absurd h (small_range hn h100 hk)
  -- pass to a prime exponent `q ∣ k`
  obtain ⟨q, hqp, c, rfl⟩ := Nat.exists_prime_and_dvd (by omega : k ≠ 1)
  have h' : numDerangements n = (a ^ c) ^ q := by rw [h, ← pow_mul, mul_comm]
  by_cases hle : q ≤ K
  · rcases eq_pow_reduction hB (by omega) hqp.pos h' with hp | ⟨r, s, b, hr, hs, hnb⟩
    · exact hp
    · exfalso
      subst hnb
      have h4 := hC q r s b (a ^ c) hqp hle hr hs hnX h'
      omega
  · have hpow : 2 ^ (K + 1) ≤ 2 ^ q := Nat.pow_le_pow_right (by decide) (by omega)
    exact large_exponent_reduction hB (by omega) (by omega) h'

/-- **Theorem 3.**  Assume the table up to `2 ^ 40` and the search for prime exponents up to 97
and indices up to `10 ^ 28`.  If `4 < n ≤ 10 ^ 28` and `D(n) = a ^ k` with `k ≥ 2`, then `n - 1`
is divisible by a prime `p > 2 ^ 40` with `p ∣ 1! + ⋯ + (p-1)!`. -/
theorem main_statement (hB : TableUpTo (2 ^ 40)) (hC : FamilySearch 97 (10 ^ 28))
    {n a k : ℕ} (hn : 4 < n) (hnX : n ≤ 10 ^ 28) (hk : 2 ≤ k)
    (h : numDerangements n = a ^ k) :
    ∃ p : ℕ, p.Prime ∧ 2 ^ 40 < p ∧ p ∣ n - 1 ∧ DvdFactorialSum p :=
  perfect_power_requires_large_prime hB hC (by norm_num) hn hnX hk h

end DerangementPowers

#print axioms DerangementPowers.dvd_cofactor_iff
#print axioms DerangementPowers.padicValNat_numDerangements
#print axioms DerangementPowers.dvd_padicValNat_of_eq_pow
#print axioms DerangementPowers.eq_pow_dichotomy
#print axioms DerangementPowers.large_exponent
#print axioms DerangementPowers.square_shape
#print axioms DerangementPowers.small_range
#print axioms DerangementPowers.Cfg.sound
#print axioms DerangementPowers.squareSearch_lean
#print axioms DerangementPowers.oddSearch_lean
#print axioms DerangementPowers.not_sq_le_two_pow_forty
#print axioms DerangementPowers.not_prime_pow_le_two_pow_forty
#print axioms DerangementPowers.tableUpTo_two_pow_twenty
#print axioms DerangementPowers.perfect_power_requires_large_prime_of_table
#print axioms DerangementPowers.not_perfect_power_of_table
#print axioms DerangementPowers.not_perfect_power_le_two_pow_twenty
#print axioms DerangementPowers.eq_four_of_perfect_power_le_two_pow_twenty
#print axioms DerangementPowers.not_perfect_power_le_two_pow_forty
#print axioms DerangementPowers.eq_four_of_perfect_power
#print axioms DerangementPowers.perfect_power_requires_new_prime
#print axioms DerangementPowers.perfect_power_requires_prime_above_two_pow_forty
#print axioms DerangementPowers.not_pow_of_small_prime_factor
#print axioms DerangementPowers.perfect_power_requires_large_prime
#print axioms DerangementPowers.main_statement
#print axioms DerangementPowers.square_requires_large_prime
#print axioms DerangementPowers.tableUpTo_sixty
