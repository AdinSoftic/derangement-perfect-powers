#!/bin/sh
# Repeats the computations of README.md.  Usage: sh run_all.sh [threads]
# The Lean check is separate: "lake exe cache get" once in this directory, then
# "python3 lean_check.py", which runs "lake env lean DerangementPowers.lean" (about 6 minutes,
# 12 GB of memory) and prints PASS or FAIL.  Theorems 1, 2, 4 and 5, each with the assumptions
# stated in README.md, need only that check.  The commands below are the search of Theorem 3
# and the second computations of section 4.  They write four files in logs/ again (README.md,
# section 6).
set -e
T=${1:-8}
X=10000000000000000000000000000        # 10^28
ODD="3 5 7 11 13 17 19 23 29 31 37 41 43 47 53 59 61 67 71 73 79 83 89 97"
mkdir -p logs
gcc -O2 -fopenmp -Wall -Wextra -o family_sieve family_sieve.c
gcc -O2 -fopenmp -Wall -Wextra -o square_family/k3_bitsieve square_family/k3_bitsieve.c
gcc -O2 -fopenmp -Wall -Wextra -o table_check table_check.c

# small checks (section 4, checks 2, 3, 6 and 8)
python3 family_check.py exact 1000
python3 family_check.py lemma 3000
python3 pure_family.py selftest
python3 square_family/square_check.py exact 60
python3 lean_check.py selftest                              # the pass/fail decision of lean_check.py; needs no Lean
./table_check 1048576 > logs/check_table_2pow20.txt        # check 9: 36 seconds on 6 threads

# the search (section 3.2); the line for k = 2 takes about two hours on 10 threads
for k in $ODD; do ./family_sieve $k $X $T; done > logs/run_odd_1e28_full.txt
./family_sieve 2 $X $T > logs/run_k2_1e28.txt
grep -h "^SURVIVOR" logs/run_k2_1e28.txt logs/run_odd_1e28_full.txt

# second computation for every exponent (section 4, the table and checks 4, 6 and 8)
python3 family_check.py recount 2 100000000000000 ./family_sieve $T           # squares, up to 10^14 only
for k in $ODD; do python3 family_check.py recount $k $X ./family_sieve $T; done    # k = 3 takes 13 minutes on 6 processes
python3 square_family/square_check.py recount 30000000 square_family/k3_bitsieve
square_family/k3_bitsieve 100000000000000 $T count                             # squares, v <= 10^14: 30 minutes on 8 threads
python3 pure_family.py $X > logs/run_pure_1e28.txt

# the direct sieve up to 10^12 (section 4, check 7): 80 minutes on 12 threads
gcc -O2 -fopenmp -o direct_sieve/power_sieve direct_sieve/power_sieve.c
direct_sieve/power_sieve 1000000000000 $T
