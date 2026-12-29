# How the search sections of `DerangementPowers.lean` were written

Nothing in this directory is part of the proof. Lean checks every search in
`DerangementPowers.lean`. A wrong list of primes makes that check fail; it cannot make a
false statement pass.

| File | Content |
|---|---|
| `header.txt`, `part1_theory.lean.txt` to `part6_results.lean.txt` | the parts of the Lean file that are written directly, not by the scripts below |
| `model2.py` | the block search of the Lean file (section "A sieve on whole blocks of indices") in Python, definition by definition. It says whether a search succeeds, how many classes it visits and how many bytes of patterns it reads |
| `model3.py` | chooses the wheel and the groups of primes for one search |
| `plan_run.py` | plans one search, runs the model over the whole range, cuts the search into segments and saves the result in `plans/` |
| `fam_lists.py` | the primes for the exponents 11 to 79, whose indices are tested one at a time (it also writes a list for the exponent 7, which the Lean file does not use) |
| `make_plans.sh` | the commands for all plans |
| `plans/` | the saved plans: primes, bounds and segments of every search |
| `emit.py` | writes the Lean text of the three search sections from `plans/` |
| `assemble.py` | joins the parts and the three sections to `DerangementPowers.lean` |
| `counts.py` | the numbers of cases in section 3.1 of the main README |
| `kernel_tests/` | four small Lean files for the measurement on numbers with equal low bits (below): `W_same`, `W_diff` with the `match`, `G_same`, `G_diff` without it |

    sh make_plans.sh          # one minute; writes plans/*.json again, equal apart from the field model_seconds (a run time)
    python3 assemble.py ../DerangementPowers.lean "about six minutes" "12 GB"
    python3 counts.py

The second command writes the Lean file of this repository again, byte for byte.

## What the plans take into account

Measured with Lean 4.33.1 on the machine named in the main README.

- "and", shifts and comparisons of natural numbers run at about 1 GB of operand per second
  in the Lean kernel.
- One step of a recursive definition costs 20 to 60 microseconds. One class of the wheel
  that the search visits costs about 0.17 milliseconds and 62 KB of memory. So the wheel is
  nested (a class that one wheel prime excludes is left before the next prime is looked at),
  and several primes share one pattern.
- The kernel keeps the intermediate numbers of a theorem until the theorem is checked. So a
  search is cut into segments, one theorem each, with at most 3 GB of shifted patterns and
  results of the "and" in one segment.
- With `set_option Elab.async false` the memory of one theorem is free before the next one
  starts. In a test with six segments of 2 GB the peak was 9.3 GB with this option and
  21.2 GB without it.
- Numbers that agree in their low 64 bits are slow in one situation. A loop passed 40,000
  numbers c * 2^64 + 1 through `match m with | 0 => f 0 | j + 1 => f (j + 1)`: the check was
  stopped after 15 minutes without a result. With numbers whose low bits differ the same
  loop took 4.7 seconds, and without the `match` both loops took about 4 seconds. The cause
  inside the kernel is not established. The indices n = 3^r 11^s 2^k + 1 agree in their low
  k bits, for k = 67, 71, 73, 79 in all of the low 64. The search for the exponents 11 to 79
  therefore compares (X - 1) / b^k with 3^r 11^s before it forms n, and forms n only when
  n <= X.
- A `decide +kernel` that fails is followed by a diagnosis that can run for many minutes.
  Run the model first, and compile with a time limit.
- The table of section 2 of the main README at 2^22 instead of 2^20 did not pass: the kernel
  stopped with "deterministic timeout" after 107 seconds and 22.9 GB.
