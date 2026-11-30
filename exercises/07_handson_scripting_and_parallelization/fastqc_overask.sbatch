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

# Carga dependencias
module load FastQC   # [CONFIRMAR: nombre y versión del módulo instalado con EasyBuild, p. ej. FastQC/0.12.1-Java-11]

echo "[INFO] Node: $(hostname)"
echo "[INFO] Starting FastQC at $(date)"

mkdir -p 01-fastqc-demo-results
fastqc \
  ../00-reads/virus1_R1.fastq.gz \
  ../00-reads/virus1_R2.fastq.gz \
  -o 01-fastqc-demo-results

echo "[INFO] Finished at $(date)"
