#!/bin/bash
# Part 3 main runs: COMBINE step, run on the HPC after all 20 array jobs succeed
#
# Don't qsub this by hand: code/part3_submit.sh submits it with
#     qsub -W depend=afterok:<array job ID> code/part3_combine.sh
# so PBS holds it until EVERY job of part3_hpc.sh has finished without error.
#
# What it does (one small job):
#   1. moves the array jobs' .o/.e files (and the test job's) into results/part3_runs/logs/
#   2. Rscript code/part3_combine.R -> results/part3_summary.rda (a few MB; commit this)

#PBS -N part3_combine
#PBS -l walltime=00:30:00
#PBS -l select=1:ncpus=1:mem=4gb

cd "$PBS_O_WORKDIR"

module load tools/prod
module load R

echo "Combine job starting on $(hostname) at $(date)"

mkdir -p results/part3_runs/logs
mv part3_hpc.[oe]* part3_test.[oe]* results/part3_runs/logs/ 2>/dev/null

set -e
Rscript code/part3_combine.R

echo "Combine job finished at $(date)"
