#!/bin/bash
#SBATCH --job-name=fastqc_fail
#SBATCH --partition=test
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=00:05:00
#SBATCH --output=logs/%x-%j.out
#SBATCH --error=logs/%x-%j.err

set -euo pipefail

# Software: entorno común del curso (se ejecuta con micromamba run, sin módulos).

mkdir -p 01-fastqc-demo-results
/data-ciber/infec/hpccourse/common/bin/micromamba run -p /data-ciber/infec/hpccourse/common/envs/curso_hpc \
  fastqc \
  ../00-reads/does_not_exist_R1.fastq.gz \
  -o 01-fastqc-demo-results

echo "[INFO] Finished at $(date)"
