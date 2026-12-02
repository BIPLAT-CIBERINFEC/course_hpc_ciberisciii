#!/bin/bash
#SBATCH --job-name=nf_demo
#SBATCH --partition=test
#SBATCH --time=02:00:00   # controlador: nf-core/demo termina en mucho menos
#SBATCH --cpus-per-task=2                 # Recursos SOLO para el controlador de Nextflow
#SBATCH --mem=2G
#SBATCH --output=logs/%x-%j.out
#SBATCH --error=logs/%x-%j.err

set -euo pipefail

# Carga dependencias
module purge
module load Nextflow    # [CONFIRMAR: nombre y versión del módulo instalado con EasyBuild]
module load apptainer   # [CONFIRMAR: módulo o instalación de sistema]
# Apptainer ejecuta los contenedores de cada tarea; su caché va a /scratch, no al home.
export APPTAINER_CACHEDIR="$PWD/apptainer_cache"
# Limita la memoria de la JVM del controlador (el job tiene solo 2G)
export NXF_OPTS='-Xms256m -Xmx1g'

mkdir -p 01-nextflow-demo-results

# Ejecuta nf-core/demo (workflow preparado)
# Importante: le indicamos que lea el archivo de configuración
nextflow run nf-core/demo -r 1.0.2 \
  -profile test,apptainer \
  -c nextflow.config \
  --outdir 01-nextflow-demo-results \
  -resume
