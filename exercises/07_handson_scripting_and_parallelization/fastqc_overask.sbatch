#!/bin/bash
#SBATCH --job-name=fastqc_overask
#SBATCH --partition=test
#SBATCH --cpus-per-task=2
# 2T supera los 2.058.200 MB del nodo más grande (fn01)
#SBATCH --mem=2T
#SBATCH --time=00:05:00
#SBATCH --output=logs/%x-%j.out
#SBATCH --error=logs/%x-%j.err

set -euo pipefail

# Software: entorno común del curso (se ejecuta con micromamba run, sin módulos).

echo "[INFO] Node: $(hostname)"
echo "[INFO] Starting FastQC at $(date)"

mkdir -p 01-fastqc-demo-results
/data-ciber/infec/hpccourse/common/bin/micromamba run -p /data-ciber/infec/hpccourse/common/envs/curso_hpc \
  fastqc \
  ../00-reads/virus1_R1.fastq.gz \
  ../00-reads/virus1_R2.fastq.gz \
  -o 01-fastqc-demo-results

echo "[INFO] Finished at $(date)"
