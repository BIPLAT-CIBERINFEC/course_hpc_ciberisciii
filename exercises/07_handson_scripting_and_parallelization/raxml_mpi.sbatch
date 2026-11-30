#!/bin/bash
#SBATCH --job-name=raxml_mpi
#SBATCH --partition=test
#SBATCH --nodes=2                 # <-- nº de nodos
#SBATCH --ntasks=8                # total procesos MPI
#SBATCH --ntasks-per-node=4       # <-- nº procesos MPI por nodo
#SBATCH --cpus-per-task=2         # dos hilos por proceso MPI híbrido
#SBATCH --mem=8G
#SBATCH --time=00:45:00
#SBATCH --output=logs/%x-%j.out
#SBATCH --error=logs/%x-%j.err

# Carga dependencias (antes de set -u: los módulos pueden usar variables sin definir)
module load openmpi5/5.0.3
module load RAxML   # [CONFIRMAR: nombre del módulo de RAxML híbrido, si hace falta cargar antes gnu13 y si funciona con set -u]

set -euo pipefail

# Cada ejecución usa su propio directorio, identificado con el ID de Slurm.
mkdir -p "05-raxml_mpi-results/raxml_${SLURM_JOB_ID}"

# Pausa didáctica: permite observar la reserva multinodo con squeue.
echo "[INFO] Recursos MPI reservados; RAxML comenzará en 60 segundos."
sleep 60

# Ejecuta tantos procesos MPI como tareas (8) y cada uno usa las CPU por tarea (2): se toman de las directivas #SBATCH.
mpirun -np "$SLURM_NTASKS" raxmlHPC-HYBRID-AVX2 \
  -T "$SLURM_CPUS_PER_TASK" \
  -s data/raxml_demo.phy \
  -m GTRCAT \
  -p 12345 \
  -# 8 \
  -n ML_searches \
  -w "$PWD/05-raxml_mpi-results/raxml_${SLURM_JOB_ID}"
