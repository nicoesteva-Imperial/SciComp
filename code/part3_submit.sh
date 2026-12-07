#!/bin/bash
# Part 3 main runs: submit the WHOLE HPC pipeline with one command (design notes section 11)
#
# Run on the HPC login node, FROM THE PROJECT ROOT, after the test job worked:
#     cd ~/SciComp
#     git pull
#     bash code/part3_submit.sh
#
# What it does:
#   1. qsub code/part3_hpc.sh       -> 20 simulation jobs (array job)
#   2. qsub code/part3_combine.sh   -> 1 job that WAITS (depend=afterok) until all
#                                      20 have succeeded, then pools the 1,170 runs
#                                      into results/part3_summary.rda
#
#   part3_hpc.sh [1..20] ──all finished OK──► part3_combine.sh
#
# Afterwards (check with: qstat -u $USER -t):
#     git add results/part3_summary.rda results/part3_runs/logs
#     git commit -m "Part 3 HPC results (job <ID>)" && git push
#
# HPC budget: 21 jobs (+ the 1 test job = 22 of the 100 allowed for Part 3).

set -e

array_script="code/part3_hpc.sh"
combine_script="code/part3_combine.sh"
log_dir="results/part3_runs/logs"

if ! command -v qsub > /dev/null; then
  echo "ERROR: qsub not found. Run this on the HPC login node, not on the laptop." >&2
  exit 1
fi
if [ ! -f "$array_script" ] || [ ! -f "$combine_script" ]; then
  echo "ERROR: run this from the project root (cd ~/SciComp)." >&2
  exit 1
fi

mkdir -p "$log_dir"

array_id=$(qsub "$array_script")
echo "Submitted simulations:  $array_id"

combine_id=$(qsub -W depend=afterok:"$array_id" \
                  -o "$PWD/$log_dir/part3_combine.o" \
                  -e "$PWD/$log_dir/part3_combine.e" \
                  "$combine_script")
echo "Submitted combine step: $combine_id  (waits for $array_id)"

echo
echo "Check progress with:  qstat -u $USER -t"
echo "The combine job shows status H (held) until the simulations are done."
