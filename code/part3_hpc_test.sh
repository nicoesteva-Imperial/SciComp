#!/bin/bash
# Part 3: ONE small test job on the HPC before the real array (design notes section 11)
#
# Submit FROM THE PROJECT ROOT on the cluster:
#     cd ~/SciComp
#     qsub code/part3_hpc_test.sh
#
# Runs job 1's first 2 runs (about 4 min) into results/part3_runs/, exactly as the
# real job 1 would. Checks the modules, paths, timing and saving. The 2 files it
# writes are kept: the real job 1 skips them later.
# Check afterwards:  ls results/part3_runs/   (2 files)   and   cat part3_test.o*  part3_test.e*
#
# HPC budget: counts as 1 of the 100 Part 3 jobs.

#PBS -N part3_test
#PBS -l walltime=00:30:00
#PBS -l select=1:ncpus=1:mem=2gb

cd "$PBS_O_WORKDIR"

module load tools/prod
module load R

echo "Test job starting on $(hostname) at $(date)"
JOB_INDEX=1 RUN_LIMIT=2 Rscript code/part3_hpc.R
echo "Test job finished at $(date)"
