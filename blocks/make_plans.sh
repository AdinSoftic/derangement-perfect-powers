#!/bin/sh
# Chooses the primes and the segments of every block search again and writes plans/*.json.
# usage: sh make_plans.sh     (in this directory; about one minute)
# The number 3.0 is the size of one segment in GB of bit patterns.
set -e
cd "$(dirname "$0")"
mkdir -p plans
X80=1208925819614629174706176      # 2^80
X40=1099511627777                  # 2^40 + 1
python3 plan_run.py 3.0 \
  "sqA={\"kind\": \"sq\", \"e\": 1, \"V\": 640000000000}" \
  "sqB={\"kind\": \"sq\", \"e\": 5, \"V\": 640000000000}" \
  "fam3={\"kind\": \"fam\", \"k\": 3, \"r\": 0, \"s\": 0, \"X\": $X80, \"opts\": {\"qcap\": 400, \"flat_only\": true}}" \
  "fam5={\"kind\": \"fam\", \"k\": 5, \"r\": 0, \"s\": 0, \"X\": $X80, \"opts\": {\"qcap\": 700, \"ascending\": true, \"wheel_max\": 1, \"cand\": 3, \"flat_only\": true}}" \
  "fam7={\"kind\": \"fam\", \"k\": 7, \"r\": 0, \"s\": 0, \"X\": $X80, \"opts\": {\"qcap\": 1000, \"ascending\": true, \"wheel_max\": 1, \"cand\": 3, \"flat_only\": true}}" \
  "allA={\"kind\": \"all2\", \"c\": 4, \"X\": $X40}" \
  "allB={\"kind\": \"all2\", \"c\": 6, \"X\": $X40}"
for k in 3 5 7 11 13 17 19 23 29 31 37; do
  python3 plan_run.py 3.0 "all$k={\"kind\": \"allk\", \"k\": $k, \"X\": $X40}"
done
python3 fam_lists.py
