#!/bin/bash
#SBATCH --job-name=fastqc_fail
#SBATCH --partition=test
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=00:05:00
#SBATCH --output=logs/%x-%j.out
#SBATCH --error=logs/%x-%j.err

set -euo pipefail

# Carga dependencias
module load FastQC   # [CONFIRMAR: nombre y versión del módulo instalado con EasyBuild, p. ej. FastQC/0.12.1-Java-11]

mkdir -p 01-fastqc-demo-results
fastqc \
  ../00-reads/does_not_exist_R1.fastq.gz \
  -o 01-fastqc-demo-results

echo "[INFO] Finished at $(date)"
