#!/usr/bin/env python3
"""Writes DerangementPowers.lean from the parts in this directory.

usage: python3 assemble.py OUT ["check time" "memory"]

header.txt and part*.lean.txt are written directly, not by a script.  The three sections with
the block searches are written by emit.py from the plans in plans/ (see README.md in this
directory)."""
import os, sys
sys.dont_write_bytecode = True
OUT = os.path.abspath(sys.argv[1])
CHECK = sys.argv[2] if len(sys.argv) > 2 else "about six minutes"
MEM = sys.argv[3] if len(sys.argv) > 3 else "about 12 GB"
os.chdir(os.path.dirname(os.path.abspath(__file__)))
import emit

def part(name):
    return open(name).read()

AXIOMS = [
    "dvd_cofactor_iff", "padicValNat_numDerangements", "dvd_padicValNat_of_eq_pow", "eq_pow_dichotomy",
    "large_exponent", "square_shape", "small_range", "Cfg.sound", "squareSearch_lean", "oddSearch_lean",
    "not_sq_le_two_pow_forty", "not_prime_pow_le_two_pow_forty", "tableUpTo_two_pow_twenty",
    "perfect_power_requires_large_prime_of_table", "not_perfect_power_of_table",
    "not_perfect_power_le_two_pow_twenty", "eq_four_of_perfect_power_le_two_pow_twenty",
    "not_perfect_power_le_two_pow_forty", "eq_four_of_perfect_power",
    "perfect_power_requires_new_prime", "perfect_power_requires_prime_above_two_pow_forty",
    "not_pow_of_small_prime_factor", "perfect_power_requires_large_prime", "main_statement",
    "square_requires_large_prime", "tableUpTo_sixty",
]

header = part("header.txt").replace("@CHECK@", CHECK).replace("@MEM@", MEM)
out = (header + part("part1_theory.lean.txt") + part("part2_table.lean.txt") + part("part3_tests.lean.txt")
       + part("part4_sieve.lean.txt") + "\n" + emit.sec_squares(640000000000) + "\n\n" + emit.sec_odd() + "\n\n"
       + part("part5_example.lean.txt") + emit.sec_all() + "\n\n" + part("part6_results.lean.txt")
       + "\nend DerangementPowers\n\n" + "".join(f"#print axioms DerangementPowers.{a}\n" for a in AXIOMS))
open(OUT, "w").write(out)
print("lines", out.count("\n"), "bytes", len(out.encode()), "axiom reports", len(AXIOMS))
