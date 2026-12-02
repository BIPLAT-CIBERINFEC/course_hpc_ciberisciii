#!/bin/bash
# Ejemplo exclusivo para el docente: nf-core/bacass en la rama de desarrollo.
# El perfil `test` de bacass utiliza el conjunto mínimo de lecturas cortas.
#SBATCH --job-name=nf_bacass_dev
#SBATCH --partition=test
#SBATCH --time=12:00:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
#SBATCH --output=logs/%x-%j.out
#SBATCH --error=logs/%x-%j.err

set -euo pipefail

# Carga dependencias
module purge
module load Nextflow    # [CONFIRMAR: nombre y versión del módulo; que sirve para nf-core/bacass -r dev]
module load apptainer   # [CONFIRMAR: módulo o instalación de sistema]
export APPTAINER_CACHEDIR="$PWD/apptainer_cache"

# El controlador usa estos recursos; las tareas del pipeline se envían a Slurm
# con los recursos definidos por etiquetas en bacass_ciberhpc.config.
# Run test
nextflow run nf-core/bacass -r dev \
  -profile test,apptainer \
  -c "$PWD/bacass_ciberhpc.config" \
  --assembler 'megahit' \
  --outdir "02-bacass-results" \
  -resume

