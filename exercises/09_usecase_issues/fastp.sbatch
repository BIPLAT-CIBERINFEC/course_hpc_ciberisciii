#!/usr/bin/env bash
#SBATCH --job-name=fastp
#SBATCH --partition=test
#SBATCH --time=04:00:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
#SBATCH --array=1-3
#SBATCH --output=logs/logs_%x-%A_%a.log

# Se lanza desde la carpeta 01-fastp de tu proyecto en /scratch (donde existe logs/):
#   sbatch --chdir="$PWD" fastp.sbatch

module load apptainer   # [CONFIRMAR: módulo o instalación de sistema]
set -euo pipefail


sample=$(sed -n "${SLURM_ARRAY_TASK_ID}p" "../samples_id.txt")
# -w: hilos de fastp; -h/-j: informes HTML y JSON propios de cada muestra
apptainer exec --bind "$PWD/../../" /data-ciber/infec/hpccourse/common/images/fastp.sif fastp -w 2 \
  -i ../00-reads/${sample}_R1.fastq.gz -I ../00-reads/${sample}_R2.fastq.gz \
  -o ../01-fastp/trimmed_${sample}_R1.fastq.gz -O ../01-fastp/trimmed_${sample}_R2.fastq.gz \
  -h ../01-fastp/${sample}_fastp.html -j ../01-fastp/${sample}_fastp.json
