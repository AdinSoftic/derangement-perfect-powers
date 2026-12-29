# Perfect powers among the derangement numbers (OEIS A000166)

Produced by an AI assistant (Claude, Anthropic) in December 2026; some declarations of the Lean
file go back to an earlier AI model in the same project (Qwen, run locally). The owner of this
repository ran the sessions and publishes the result as it is; the owner makes no mathematical
claim of their own. Theorems 1 and 5 and the first statement of Theorem 4 rest only on a Lean
check that anyone can repeat (section 6). Theorem 2 and the second statement of Theorem 4
assume in addition a published table of primes (B below), and Theorem 3 assumes that table and
the output of a search program (C2 below); the Lean check does not cover B or C2. No
mathematician has refereed this text.

D(n) = A000166(n) = 1, 0, 1, 2, 9, 44, 265, 1854, ... is the number of permutations of n
elements without a fixed point. In a comment in A000166 dated Jan 09 2025, Zhi-Wei Sun
conjectures that D(n) with n > 2 is a perfect power only for n = 4, where D(4) = 9 = 3^2,
and states that this has been verified for n <= 1000.

Notation: F(q) = 1! + 2! + ... + (q-1)!. A prime p divides F(p) exactly when p is a term
of A057245. The primes 3 and 11 have this property.

## Statement

**Theorem 1.** D(n) is not a perfect power for 4 < n <= 2^20 + 1 = 1048577.

**Theorem 2.** Assume that 3 and 11 are the only primes p < 2^40 with p | F(p) (B below,
taken from published computations). Then D(n) is not a perfect power for
4 < n <= 2^40 + 1 = 1099511627777.

**Theorem 3.** Assume B and the result of a search program (C2 below). Let 4 < n <= 10^28
and suppose D(n) = a^k with integers a and k >= 2. Then n - 1 is divisible by a prime
p > 2^40 with p | F(p).

**Theorem 4.** Let 4 < n <= 2^80 = 1208925819614629174706176 and suppose D(n) = a^k with
integers a and k >= 2. Then n - 1 is divisible by a prime p > 2^20 with p | F(p). If B
holds, then p > 2^40.

**Theorem 5.** Let 4 < n <= 2^40 + 1 and let k be divisible by a prime q <= 37. Then D(n)
is not a k-th power. In particular D(n) is not a square and not a cube.

Theorems 1 and 5 and the first statement of Theorem 4 are proved completely in Lean 4: no
assumption, and no program outside Lean. Theorems 2 and 3 and the second statement of
Theorem 4 are proved in Lean 4 from their assumptions; Lean does not check the assumptions.

So a counterexample to the conjecture with n <= 2^80 needs a prime term of A057245 above
2^20, and that prime has to divide n - 1. This needs no assumption. If B is right, the prime
is above 2^40. If B and C2 are right, the same holds for n <= 10^28. The only prime terms
known are 3 and 11.

## What the statements rest on

| | Ingredient | Used in | Status |
|---|---|---|---|
| A | A lemma on the p-adic valuation of D(n), and the reductions that follow from it | 1, 2, 3, 4. Theorem 5 uses only step 1 of section 1 (the period) | Proved. Checked by Lean 4 with Mathlib: `DerangementPowers.lean` |
| T | 3 and 11 are the only primes p <= 2^20 with p \| F(p) | 1, 4 | Proved. Computed by the Lean kernel inside `DerangementPowers.lean` |
| B | 3 and 11 are the only primes p < 2^40 with p \| F(p) | 2, 3, second statement of 4 | Published computations: [AT] for p < 2^34, Table 1 of [ABT] for 2^34 < p < 2^40 (section 2). Not repeated here |
| C1 | Searches with 1.26 * 10^13 cases (section 3.1). They contain every index n <= 2^80 that the reductions of A leave, and, up to 2^40 + 1, every n for the odd prime exponents up to 37 and every n = 4 or 6 modulo 8 for the exponent 2 | 1, 2, 4, 5 (and 3 for n <= 100) | Done by the Lean kernel inside `DerangementPowers.lean`. No program outside Lean |
| C2 | A search over the indices n = 3^r 11^s b^k + 1 <= 10^28 for the prime exponents k <= 97 | 3 | Program `family_sieve.c`. Every exponent has a second, separate computation (section 4). Not formally verified |

Theorem 1 is the Lean theorem `not_perfect_power_le_two_pow_twenty`. It has no hypothesis.
Theorem 2 is the Lean theorem `not_perfect_power_le_two_pow_forty`. Its only hypothesis is B,
written as `TableUpTo (2^40)` (the Lean text has p <= 2^40; this is the same statement,
because 2^40 is not a prime). Theorem 3 is the Lean theorem `main_statement` with the two
hypotheses `TableUpTo (2^40)` and `FamilySearch 97 (10^28)`, that is B and C2. Theorem 4 is
`perfect_power_requires_new_prime` (no hypothesis) and
`perfect_power_requires_prime_above_two_pow_forty` (hypothesis `TableUpTo (2^40)`).
Theorem 5 is `not_pow_of_small_prime_factor` (no hypothesis). The Lean file does not prove B
or C2.

## 1. The lemma (A)

Let S(n) = (-1)^n D(n). From D(n) = n D(n-1) + (-1)^n one gets S(0) = 1 and
S(n) = 1 - n S(n-1).

1. For every q >= 1 the sequence S(n) mod q has period q: S(q) = 1 - q S(q-1) is 1 = S(0)
   modulo q, and the recurrence only uses n modulo q.
2. S(q-1) = 0! + 1! + ... + (q-1)! modulo q: unrolling the recurrence gives
   S(m) = sum over i of (-1)^i m(m-1)...(m-i+1), and for m = q - 1 the i-th term is
   (-1)^i (-1)^i i! modulo q.
3. D(n) = (n-1) E(n) with E(n) = D(n-2) + D(n-1) = (-1)^n (S(n-2) - S(n-1)). If q divides
   n - 1, then n - 1 is 0 and n - 2 is q - 1 modulo q, so by 1 and 2

       E(n) = (-1)^n (S(q-1) - S(0)) = (-1)^n F(q)   (mod q).

**Lemma.** Let n >= 2 and let q divide n - 1. Then q divides E(n) if and only if q divides
F(q). In particular, for a prime p dividing n - 1 that does not divide F(p), the p-adic
valuations satisfy v_p(D(n)) = v_p(n-1); and if moreover D(n) = a^k, then k divides
v_p(n-1).

For p = 3 and p = 11: F(9) = 46233 is divisible by 9 and F(27) is not divisible by 27, so
27 | n - 1 implies v_3(D(n)) = v_3(n-1) + 2. F(11) = 4037913 is divisible by 11 and F(121)
is not divisible by 121, so 121 | n - 1 implies v_11(D(n)) = v_11(n-1) + 1.

Three consequences, for D(n) = a^k:

- **Dichotomy** (n >= 2, k >= 1). Either n - 1 is divisible by a prime p other than 3 and
  11 with p | F(p), or n = 3^r 11^s b^k + 1 with 0 <= r, s < k. (Every prime other than 3
  and 11 occurs in n - 1 with an exponent divisible by k.)
- **Large exponents** (100 < n < 2^k). n - 1 is divisible by a prime p other than 3 and 11
  with p | F(p). (Otherwise a prime p of n - 1 other than 3 and 11 would give p^k | n - 1,
  which is impossible for n < 2^k; so n - 1 = 3^r 11^s, and the two valuations above give
  k <= r + 2 or k <= s + 1, again impossible for 100 < n < 2^k.)
- **Squares** (k = 2, n > 4). Either n - 1 is divisible by a prime p other than 3 and 11
  with p | F(p), or n = 3 v^2 + 1 with v = 1 or 5 modulo 6. (By step 1, D(n) is S(r) or
  -S(r) modulo every divisor of n - r. For odd n this gives -1 modulo n and modulo n - 2,
  and one of these is 3 modulo 4: no square. For even n it gives -2 modulo n - 3, so n is
  4 or 6 modulo 8, and -44 modulo n - 5, so 11 does not divide n - 1. Of the four forms
  b^2 + 1, 3 b^2 + 1, 11 b^2 + 1, 33 b^2 + 1 only the second is left, with b odd, and
  3 | b would make v_3(D(n)) odd.)

Lean names: `dvd_cofactor_iff`, `padicValNat_numDerangements`, `dvd_padicValNat_of_eq_pow`,
`eq_pow_dichotomy`, `large_exponent`, `square_shape`. The lemma is the finite form of a
statement of Miska [M, Remark 3 and formula (34)], who uses the p-adic series
1! + 2! + 3! + ... and n = 1 + p^l.

## 2. The table (T and B)

**Up to 2^20, inside Lean (T).** Let N = 2^20. A prime p <= N with p | F(p) divides N!, and
it divides 1! + 2! + ... + (N-1)!, because j! is divisible by p for j >= p. So p divides the
greatest common divisor of these two numbers. The Lean kernel computes both numbers (5.9
million decimal digits each, by a product tree) and their greatest common divisor. It is
99 = 3^2 * 11, so p is 3 or 11. Lean name: `tableUpTo_two_pow_twenty`.

**Up to 2^40, from the literature (B).** Write !p = 0! + 1! + ... + (p-1)! = F(p) + 1 and
r_p = !p mod p. Then p | F(p) means r_p = 1.

- [AT], Section 1: "We have calculated and recorded the residues r_p = !p mod p for all
  primes p < 2^34." and "Our search verifies that there are no new solutions to
  p | 1! + 2! + ... + (p-1)! for p < 2^34." The known solutions are p = 3 and p = 11.
- [ABT], Section 3: "We calculated and stored r_p for all primes p less than 2^40." and
  "The new search covered the interval (2^34, 2^40)." This paper does not state the result
  for r_p = 1 in words. It is read off its Table 1, "The 24 primes in the interval
  (2^34, 2^40) such that |r_p| < 100". The 24 values of r_p in the table are -55, 47, -24,
  -1, -87, -59, 19, 95, 24, -73, 84, -67, 72, -85, -77, 9, 52, -9, 5, 28, -92, -24, -46,
  -35. The value 1 is not among them, so no prime p in this interval has r_p = 1.

[M, Conjecture 3] states that no prime p > 11 divides F(p); Miska checked p < 10^6.

## 3. The searches (C1 and C2)

Both searches use the same test. Let q be a prime with k | q - 1. By step 1 of section 1,
D(n) is S(n mod q) or -S(n mod q) modulo q. If this residue is not 0 and its (q-1)/k-th
power is not 1 modulo q, then D(n) is not a k-th power (Fermat's little theorem). For odd
k the sign does not matter, because (q-1)/k is even.

### 3.1 Inside Lean (C1)

The Lean file defines the test as a function (`sres`, `excl`), proves that a positive
answer excludes a k-th power (`not_pow_of_excl`), and lets the Lean kernel evaluate it
(`decide +kernel`).

Most cases are tested in blocks. For indices n = f(i) with a polynomial f, the outcome of
the test with a prime q depends only on i mod q, so the indices i that q does not exclude
form a pattern of bits with period q. A few of the primes of a search form a wheel with
product M: a class of indices modulo M in which one of these primes excludes every index
is dropped at once. For each class c that is left, the indices i = c, c + M, c + 2M, ...
form a block. A block is one natural number with one bit for each of its indices, and the
test of the whole block with a further prime q is one "and" of this number with the
pattern of q, read from the right position. The Lean kernel computes with natural numbers
of any length; a block here holds up to 33 million indices. The further primes are used
in groups, and the pattern of a group has the product of its primes as period. A search
succeeds when every block ends with no index left. The Lean file proves once that a
successful search excludes every index that it covers (`Cfg.sound`). After that a search
is a list of primes and a bound.

A long search is cut into segments. A segment is one Lean theorem for a part of the
classes: the kernel keeps the numbers of one theorem in memory until that theorem is
checked. The segments are chosen so that the shifted patterns and the results of the
"and" in one of them have at most 3 GB in total. The block searches of the table (rows 2,
3, 5 and 6) have 74 such theorems and 182 GB in total.

| Range | Cases | Primes q | Lean name |
|---|---|---|---|
| 4 < n <= 100, every exponent | 96 indices n | a prime p with its exact exponent in D(n); for n = 45, 65, 76 also 7, 13, 17, 19, 73 | `small_range` |
| k = 2: n = 3 v^2 + 1, v = 1 or 5 modulo 6, 1 < v <= 640000000000 | 213,333,333,332 indices n | 58 primes between 5 and 643 | `squareSearch_lean` |
| k = 3, 5, 7: n = 3^r 11^s b^k + 1 with r, s < k and 1 <= b < 106528682, 65537, 2757, without n = 2 | 960,531,570 pairs (k, n) | 34, 19, 14 primes q = 1 (mod k) | `fam3`, `fam5`, `fam7` |
| primes k from 11 to 79: 4 < n = 3^r 11^s b^k + 1 <= 2^80 with r, s < k | 22,020 pairs (k, n), one at a time | for each k two to five primes q = 1 (mod k) | `fam11` to `fam79` |
| k = 2: every n = 4 or 6 modulo 8 with 4 < n <= 2^40 + 1 | 274,877,906,943 indices n | 60 primes between 5 and 503 | `not_sq_le_two_pow_forty` |
| odd primes k <= 37: every n with 3 <= n <= 2^40 + 1 | 12,094,627,905,525 pairs (k, n) | for each k between 12 and 41 primes q = 1 (mod k) | `not_prime_pow_le_two_pow_forty` |

For n <= 100 the certificate is a prime p that divides D(n) exactly v times. In 93 cases
v = 1, which excludes every exponent k >= 2. For n = 45, 65, 76 the exponents are
v = 2, 6, 2, and each divisor k >= 2 of v is excluded by the test above.

Every case is excluded. Rows 1 to 4 are what Theorems 1, 2 and 4 need (row 1 for
n <= 100, because the large-exponent statement needs n > 100). For the squares, n <= 2^80 means
v <= 634803334273; the search runs to 640000000000. For k = 3, 5, 7 the search takes, for
all r and s, every b from 1 below the first number whose k-th power exceeds 2^80, so most
of its indices lie above 2^80; it includes n = 4 (D(4) = 9 is not a k-th power for odd k)
and leaves out n = 2. Rows 3 and 4 together give the Lean theorem `oddSearch_lean` for
4 < n <= 2^80. Exponents k >= 83 need no search for n <= 2^80: then n < 2^k, and the
large-exponent statement applies.

Rows 5 and 6 are what Theorem 5 needs. For an odd prime k every n is tested. For k = 2
every n = 4 or 6 modulo 8 is tested; the other n are excluded by the two congruences at the
start of the Squares statement of section 1 (odd n, and n modulo 8), which use only the
period of step 1. The valuation lemma and the table are not used. An exponent all of whose
prime factors exceed 37 is outside Theorem 5; for these exponents Theorem 2 needs B.

The column "Primes q" counts the lists of the Lean file. A block that is empty early does
not reach the later primes of its list.

The primes and the segments were chosen by the scripts in `blocks/`, which contain a model
of the search in Python. They are not part of the proof: Lean checks every search.

### 3.2 The program, for n <= 10^28 (C2)

For a prime k and 0 <= r, s < k the program `family_sieve.c` goes through all b >= 1 with
n = 3^r 11^s b^k + 1 <= 10^28. For each n it takes the first 100 primes q = 1 (mod k) (for
k = 2 the first 100 odd primes) and applies the test. Indices that pass all 100 primes are
printed.

Result for all primes k <= 97 and n <= 10^28:

| k | non-empty families (r, s) | indices n tested | indices not excluded |
|---|---|---|---|
| 2 | 4 | 205,293,926,972,306 | n = 2 and n = 4 |
| 3 | 9 | 7,737,112,810 | n = 2 |
| 5 | 25 | 3,210,730 | n = 2 |
| 7 | 49 | 143,833 | n = 2 |
| 11 | 121 | 11,372 | n = 2 |
| 13 | 169 | 6,242 | n = 2 |
| 17 to 97 (19 primes) | 289 to 832 each | 832 to 3,121 each | n = 2 |

D(2) = 1 and D(4) = 9 are perfect powers, so these two indices cannot be excluded. Every
other index of these families up to 10^28 is excluded. Logs: `logs/run_k2_1e28.txt`,
`logs/run_odd_1e28_full.txt`.

## 4. Checks of the program (C2)

Each exponent has a second computation at the full bound 10^28, by a program written
separately.

| k | first computation | second computation |
|---|---|---|
| 2 | `family_sieve.c`, 4 families | the Squares statement of section 1 (Lean) and `square_family/k3_bitsieve.c`: all v = 1 or 5 modulo 6 up to 10^14, that is n = 3 v^2 + 1 <= 3 * 10^28, with another test (3 E(n) is 0 or a square modulo the first 120 primes from 5). Only v = 1 is not excluded |
| 3 to 97 | `family_sieve.c` | `family_check.py recount`: the same families enumerated again in Python, with Euler's criterion in place of the tables of the C program. For each of the 24 exponents the number of families, the number of indices, the number passing the first 16 primes and the indices not excluded are equal |

Further checks:

1. The Lean searches of section 3.1 cover the part n <= 2^80 of C2 a third time, with the
   same outcome: the exponents k <= 79 by search (k = 2 through the Squares statement), the
   exponents 83, 89 and 97 by the large-exponent statement. So the statement of Theorem 3
   depends on the program only for 2^80 < n <= 10^28 (Theorem 4).
2. `family_check.py exact 1000`: D(n) is computed exactly for n <= 1000. For the seven
   exponents k = 2, 3, 5, 7, 11, 13, 89 and the 100 primes q that the search uses for each
   (700 pairs (k, q)), the script computes the residue from the period of S, as the search
   does, and compares it with the exact D(n) mod q: 0 mismatches. The exact perfect powers
   among D(n), 2 < n <= 1000, are found by integer roots: only n = 4.
3. `family_check.py lemma 3000`: for n <= 3000 and every prime p | n - 1 with p not
   dividing F(p), the exact values satisfy v_p(D(n)) = v_p(n-1): 5572 pairs, 0 failures.
   The primes p <= 3000 with p | F(p) are 3 and 11.
4. `family_check.py recount 2 10^14`: the Python recount for k = 2, possible only up to
   n <= 10^14 (20,529,390 indices): equal to the C program.
5. The run for the odd exponents was repeated (`logs/run_odd_1e28_rerun.txt`); apart from
   the two lines with the time of day, the output is identical line by line.
6. `pure_family.py`: the 831 indices n = 3^r 11^s + 1 with 4 <= n <= 10^28 by another
   method. The valuations v_3(D(n)) and v_11(D(n)) are computed exactly; an exponent k has
   to divide both; each remaining prime k is excluded by a prime q = 1 (mod k). Only n = 4
   with k = 2 is left.
7. `direct_sieve/power_sieve.c` (an earlier program): every n <= 10^12 without using the
   lemma, for each prime exponent k <= 37, with the first 96 primes q = 1 (mod k). Not
   excluded: n = 0, 1, 2 (D = 1, 0, 1) for every k, and n = 4 for k = 2.
8. `square_family/square_check.py`: for v <= 60 the exact D(3 v^2 + 1) is a square only
   for v = 1 and the residues used by `k3_bitsieve.c` agree with exact values; for
   v <= 3 * 10^7 a Python recount equals the C program.
9. `table_check.c` (for the table T of section 2, which Lean proves): F(p) mod p by direct
   summation for the 82,025 primes p <= 2^20, without Lean. The residue is 0 only for
   p = 3 and p = 11.

Logs of all checks are in `logs/`, `direct_sieve/` and `square_family/`.

What is not checked: the programs of this section are not formally verified, so Theorem 3
depends on them. Theorems 1, 2, 4 and 5 do not. The table B is taken from the two papers; for
2^34 < p < 2^40 it rests on the completeness of Table 1 of [ABT].

## 5. Proofs

**Theorem 4.** Let X = 2^20 with the table T, or X = 2^40 with the table B. Let
4 < n <= 2^80 and D(n) = a^k with k >= 2. Replacing k by one of its prime factors, k is
prime. For n <= 100 see section 3.1, so let n > 100. Suppose that no prime p > X with
p | F(p) divides n - 1. By the table, the only primes p | F(p) that can divide n - 1 are
then 3 and 11.

- k = 2: by the Squares statement, n = 3 v^2 + 1 with v = 1 or 5 modulo 6, and
  1 < v <= 640000000000 because n <= 2^80. Excluded by the search.
- k odd, k <= 79: by the dichotomy, n = 3^r 11^s b^k + 1 with r, s < k. Excluded by the
  search.
- k >= 83: n <= 2^80 < 2^k. Excluded by the large-exponent statement.

So a prime p > X with p | F(p) divides n - 1.

**Theorems 1 and 2.** Let X be as above and 4 < n <= X + 1. A prime p > X cannot divide
n - 1 <= X. By Theorem 4, D(n) is not a perfect power.

**Theorem 5.** A k-th power is a q-th power for every prime q that divides k, so let k be a
prime <= 37. For k = 2: D(n) is not a square for odd n > 2, and for even n > 2 a square
needs n = 4 or 6 modulo 8 (the first steps of the Squares statement in section 1). The
search excludes each of these n with 4 < n <= 2^40 + 1. For odd k the search excludes every
n from 3 to 2^40 + 1.

**Theorem 3.** Let 4 < n <= 10^28 and D(n) = a^k with k >= 2. Again k is prime, and
for n <= 100 see section 3.1, so let n > 100.

- k <= 97: by the dichotomy and B, either n - 1 is divisible by a prime p > 2^40 with
  p | F(p), or n = 3^r 11^s b^k + 1 with r, s < k. The second case is excluded by C2.
- k > 97: n <= 10^28 < 2^94 < 2^k, and the large-exponent statement with B gives a prime
  p > 2^40 with p | F(p) dividing n - 1.

The proofs are checked by Lean (`perfect_power_requires_large_prime_of_table`,
`not_perfect_power_of_table`, `not_pow_of_small_prime_factor`, `main_statement`).

## 6. Files and how to repeat the checks

| File | Content |
|---|---|
| `DerangementPowers.lean` | Lean 4: section 1, the table up to 2^20, the searches of section 3.1, the five theorems |
| `lean_check.py` | runs the Lean check and decides, from the text of the Lean file and from what Lean prints, whether it passed |
| `lakefile.toml`, `lean-toolchain`, `lake-manifest.json` | make this directory a Lean project: Lean 4.33.1 and Mathlib v4.33.1 at a fixed commit |
| `blocks/` | the scripts that chose the primes of the block searches and wrote those parts of the Lean file; not part of the proof |
| `family_sieve.c` | the search of section 3.2 |
| `family_check.py`, `pure_family.py`, `table_check.c` | checks of section 4 |
| `square_family/` | second computation for k = 2 |
| `direct_sieve/` | check 7 |
| `logs/` | output of the runs |
| `run_all.sh` | the commands for the programs; the Lean check is not among them |
| `LICENSE`, `NOTICE` | Apache License 2.0; the file of the Left to Solve repository that two proofs follow |

    lake exe cache get                          # once, in this directory: fetches Mathlib v4.33.1 with its compiled files; needs elan or Lean 4.33.1
    python3 lean_check.py                       # runs "lake env lean DerangementPowers.lean" here and prints PASS or FAIL; about 6 minutes, 12 GB of memory
    python3 lean_check.py --project DIR         # the same Lean run in another Lean project DIR with Mathlib v4.33.1
    gcc -O2 -fopenmp -o family_sieve family_sieve.c
    ./family_sieve 2 10000000000000000000000000000 10     # 2 hours 5 minutes on 10 threads
    ./family_sieve 3 10000000000000000000000000000 10     # 3 seconds; likewise k = 5, ..., 97
    python3 family_check.py recount 3 10000000000000000000000000000 ./family_sieve 6    # 13 minutes
    python3 family_check.py exact 1000
    python3 family_check.py lemma 3000
    python3 pure_family.py 10000000000000000000000000000
    gcc -O2 -fopenmp -o table_check table_check.c && OMP_NUM_THREADS=6 ./table_check 1048576      # 36 seconds

The Lean check has to end without an error and has to report `propext`, `Classical.choice`
and `Quot.sound` as the only axioms. `lean_check.py` makes that decision by program, in two
steps. It reads the Lean file as text: the `#print axioms` commands have to be the last
lines of the file and stand outside the namespace, the six Lean theorems named at the end of
"What the statements rest on" have to be among them, and the file must not declare an axiom,
run code of its own, or set an option outside a short list (the first lines of the script
give every condition and its reason). Then it runs Lean and prints PASS only if Lean ends
with exit code 0 and prints nothing besides one axiom report for each of these commands (26
in this file), in their order and with no other axiom. `python3 lean_check.py selftest`
tests these decisions on 40 prepared inputs, most of them damaged; it needs no Lean. The
script does not compare the Lean statements with this text; that comparison is the reader's.

On 29 December 2026 the first two commands were run in a fresh clone of the first commit of
this repository (`a3cc836`): PASS, Lean ran 278 seconds, peak resident memory 11,974,880 kB
measured with `/usr/bin/time -v`. The output is `logs/lean_check.txt`; its first line is the
SHA-256 of the Lean file that was checked.

Times are for an ARM machine with 10 Cortex-X925 and 10 Cortex-A725 cores, gcc 13.3, Python
3.12.

The other files in `logs/` are from runs of 26 and 27 December 2026. Their lines `start`,
`real`, `user`, `sys`, `exit` and `end` come from the shell commands that started and timed
those runs, not from the programs. `run_all.sh` writes four of them again, without such
lines: `check_table_2pow20.txt`, `run_odd_1e28_full.txt`, `run_k2_1e28.txt` and
`run_pure_1e28.txt`.

## 7. Earlier work

- The valuation statement of section 1 is due to Miska [M].
- The conjecture is problem `oeis-a000166` of the Left to Solve project (lefttosolve.com),
  which formalizes open problems in Lean in public. The statements of section 1 are not
  new there. Its public repository (github.com/lefttosolve2/open-math-agents, directories
  `reductions` and `proofs`) contains, checked by Lean:
  - Heart-galaxy (27 Nov 2026, reduction R1): the period of S modulo q, the transfer of
    valuations following [M], odd n, and n modulo 8 for squares. The Lean proofs of the
    two valuation theorems of the file here (`factorization_numDerangements`,
    `dvd_factorization_of_eq_pow`) follow that reduction;
  - davidNbreslauer (1 Dec 2026, reduction R1.H2.R1) and Zauberio (proof of its step H1):
    for squares, the conditions modulo n - 3 and n - 5;
  - craftsoldier (1 Dec 2026, reduction file R1.H2.R2), joe-salamy (4 Dec 2026, reduction
    R1.H3.R3) and Deldor14 (12 Dec 2026, reduction R1.H3.R1.H2.R1): the exact powers of 3
    and 11 in D(n) for 27 | n - 1 and 121 | n - 1;
  - perturbedmuffin (1 Dec 2026, reduction R1.H3.R1): the families n = 3^r 11^s b^k + 1
    for odd prime k;
  - joe-salamy-2 (2 Dec 2026, reduction R1.H3.R4): the exponents with n < 2^k;
  - the statement for all n <= 10000 (proof of step R1.H1, 27 Nov 2026), with certificates
    of the kind used here for n <= 100;
  - ryouiki (6 Dec 2026, reduction R1.H2.R1.H3.R2): the table up to 2^40 of [AT] and [ABT]
    as a hypothesis, and a search checked by the Lean kernel for the squares
    n = 3 v^2 + 1 <= 2^40 with n = 31 or 38 modulo 121;
  - survexman (24 Dec 2026, proof of step R1.H3.R4.H3.R2.H1): the table up to 2^18, with
    the certificate that section 2 uses for 2^20: a product tree and one greatest common
    divisor, computed by the Lean kernel;
  - para1lel (24 Dec 2026, reduction R3.H3.R1) and chrisneeley (proof of its step H1): a
    search checked by the Lean kernel for odd prime exponents k with 2^k <= n and
    10000 < n <= 10^6.
- A public note there by yaosio (#2784081, 17 Dec 2026) reports a search for odd prime
  exponents that reaches further than section 3.2: k = 3 up to n <= 10^30, k = 5, 7, 11 up
  to 10^(8k), prime k >= 13 up to 10^156.
- Three notes on the board of the same problem report earlier stages of this work; they too
  were written by AI models: #1625950 (6 Dec 2026: the large-exponent statement in Lean for
  100 < n <= 262145), #2774259 (17 Dec 2026: by programs, no perfect power for
  4 < n <= 10^12) and #3247936 (27 Dec 2026: the statements of Theorems 1, 4 and 5 and the
  method of section 3.1, without the file).
- Sieves on a block of numbers held as the bits of one natural number, checked by the Lean
  kernel, are in the same repository for other problems, for example: EmadY (28 Nov 2026,
  problem `oeis-a000720`, reduction R1: a sieve of Eratosthenes with periodic masks) and
  lettucrisp (9 Dec 2026, problem `Erdos11.erdos_11.variants.finite_bound2`, reduction
  R1.H1.R1.H2.R1: a segmented sieve for square divisors). Section 3.1 applies this
  technique to the test of section 3.
- What this repository adds: one Lean file that depends only on Mathlib and proves Theorems 1
  and 5 and the first statement of Theorem 4 without a hypothesis, and Theorem 2 from the
  table alone, with every search inside Lean; one search program for all prime exponents
  k <= 97 and all indices n <= 10^28, including the squares in all four families
  n = 3^r 11^s b^2 + 1; and a second computation for every exponent.

The Lean file, the programs and this text were produced by an AI assistant (Claude, Anthropic)
in sessions that the owner of this repository ran. Some declarations of the Lean file, among
them `signedD`, `signedMod` with its lemmas and `factorialBlock`, go back to Lean proofs that a
second AI model (Qwen, run locally by the owner) found earlier in the same project. Separate
runs of the same assistant reviewed the content three times; one of them compiled the Lean file
and recounted the indices of the block searches with a program of its own, which is not in this
repository. No mathematician has refereed it.

Licence: Apache License 2.0 (file `LICENSE`), as for Mathlib and for the Left to Solve
repository. `NOTICE` names the file of that repository which two proofs of the Lean file
follow.

## References

- [AT] V. Andrejić and M. Tatarevic, Searching for a counterexample to Kurepa's
  conjecture, Math. Comp. 85 (2016), 3061-3068. arXiv:1409.0800.
- [ABT] V. Andrejić, A. Bostan and M. Tatarevic, Improved algorithms for left factorial
  residues, Inform. Process. Lett. 167 (2021), 106078. arXiv:1904.09196.
- [M] P. Miska, Arithmetic properties of the sequence of derangements, J. Number Theory
  163 (2016), 114-145. arXiv:1508.01987. The numbers of the remark, the formula and the
  conjecture cited above are those of the arXiv version.
- OEIS: A000166 (derangements), A057245 (m divides 1! + ... + m!), A100612 (!p mod p).
