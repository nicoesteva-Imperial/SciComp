#!/bin/bash
# Part 3 main runs: PBS array job script for the Imperial HPC (design notes section 11)
#
# Normally submitted by code/part3_submit.sh (with the combine step). By hand,
# FROM THE PROJECT ROOT on the cluster:
#     cd ~/SciComp
#     qsub code/part3_hpc.sh
#
# Starts 20 copies of code/part3_hpc.R; copy j gets PBS_ARRAY_INDEX = j and runs
# rows j, j + 20, ... of the run table (about 58 runs, about 1.5 h). Each run is saved
# to results/part3_runs/run_XXXX.rda as soon as it finishes; finished runs are
# skipped, so if a job hits its walltime, resubmit it (e.g. qsub -J 7-8 ...) and
# it only finishes the missing runs.
#
# Resources: about 1.5 h of work per job (local test 07/12: 36-47 s per run with
# k = 100), so 4 h walltime (about 2.5x margin), 1 CPU, 2 GB memory.
#
# HPC budget for Part 3: at most 100 jobs x 12 h in total. This array = 20 jobs.

#PBS -N part3_hpc
#PBS -J 1-20
#PBS -l walltime=04:00:00
#PBS -l select=1:ncpus=1:mem=2gb

cd "$PBS_O_WORKDIR"     # project root (where qsub was run)

# load R (same lines as Part 1; check with `module avail R` if they fail)
module load tools/prod
module load R

echo "Job $PBS_ARRAY_INDEX starting on $(hostname) at $(date)"
Rscript code/part3_hpc.R
echo "Job $PBS_ARRAY_INDEX finished at $(date)"
