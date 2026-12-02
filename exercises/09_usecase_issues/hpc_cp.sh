#!/usr/bin/env bash
set -euo pipefail

# Defaults (overridable via flags)
DATA_BASE="/data-ciber/infec/hpccourse"
SCRATCH_BASE="/scratch/infec/hpccourse"
DRY_RUN=0

# Slurm defaults (overridable via environment variables)
SRUN_PART="${SRUN_PART:-test}"
SRUN_TIME="${SRUN_TIME:-00:30:00}"
SRUN_CPUS="${SRUN_CPUS:-1}"
SRUN_MEM="${SRUN_MEM:-2G}"
SRUN_ACCOUNT="${SRUN_ACCOUNT:-}"
SRUN_EXTRA="${SRUN_EXTRA:-}"
SRUN_ARGS=(
  --partition="$SRUN_PART"
  --time="$SRUN_TIME"
  --cpus-per-task="$SRUN_CPUS"
  --mem="$SRUN_MEM"
  --quiet
)
if [[ -n "$SRUN_ACCOUNT" ]]; then SRUN_ARGS+=(--account="$SRUN_ACCOUNT"); fi
if [[ -n "$SRUN_EXTRA" ]]; then
  # Allow passing extra flags as string (e.g. "--qos short --constraint NVME")
  read -r -a _EXTRA_ARR <<< "$SRUN_EXTRA"
  SRUN_ARGS+=("${_EXTRA_ARR[@]}")
fi

USE_SRUN=1
if [[ -n "${SLURM_JOB_ID:-}" ]]; then
  USE_SRUN=0
fi

run_compute() {
  if (( USE_SRUN )); then
    srun "${SRUN_ARGS[@]}" "$@"
  else
    "$@"
  fi
}

usage() {
  cat <<EOF
Usage: $(basename "$0") [scratch->data|data->scratch] <relative_path> [options]

Options:
  --data-base PATH     Base path for data (default: $DATA_BASE)
  --scratch-base PATH  Base path for scratch (default: $SCRATCH_BASE)
  --dry-run            Pass --dry-run to rsync
  -h, --help           Show this help

Notes:
  - The copy runs on a compute node via srun, never on the login node.
  - If you already have an allocation (e.g. interactive srun), the commands run directly there.
  - The destination directory is created on the compute node.
  - The personal environments of practice 6 (micromamba/ and bioenv/) are not copied.
  - In scratch->data, work/, .nextflow*, apptainer_*/ and TMP/ are not copied either.
  - <relative_path> must not be empty or '.'.

Examples:
  # Copy a run from scratch to data
  $(basename "$0") scratch->data results/run42/ \
    --data-base /data-ciber/infec/hpccourse --scratch-base /scratch/infec/hpccourse

  # Copy references from data to scratch (dry-run)
  $(basename "$0") data->scratch refs/ --dry-run
EOF
}

# Parse positional args (mode + relative path), and options
MODE="${1:-}"; REL_PATH="${2:-}"; shift "$(( $#>0 ? 2 : 0 ))" || true

while [[ ${1:-} ]]; do
  case "$1" in
    --data-base) DATA_BASE="$2"; shift 2 ;;
    --scratch-base) SCRATCH_BASE="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unrecognized option: $1"; usage; exit 1 ;;
  esac
done

if [[ -z "${MODE}" || -z "${REL_PATH}" ]]; then
  usage; exit 1
fi

# Normalize relative path: drop the trailing slash and add it back to source and
# destination, so that the CONTENT of <relative_path> is copied into the same
# <relative_path> on the other side (with or without slash in the argument)
REL_PATH="${REL_PATH%/}"
if [[ -z "$REL_PATH" || "$REL_PATH" == "." ]]; then
  echo "ERROR: <relative_path> must not be empty or '.'" >&2
  exit 1
fi
SRC=""; DST=""
case "$MODE" in
  "scratch->data")
    SRC="${SCRATCH_BASE}/${REL_PATH}/"
    DST="${DATA_BASE}/${REL_PATH}/"
    ;;
  "data->scratch")
    SRC="${DATA_BASE}/${REL_PATH}/"
    DST="${SCRATCH_BASE}/${REL_PATH}/"
    ;;
  *) echo "ERROR: mode must be scratch->data or data->scratch" >&2; exit 1 ;;
esac

# Safety: require scratch base under /scratch
if [[ "$DST" == /scratch/* || "$SRC" == /scratch/* ]]; then
  : # looks fine
fi

# Build rsync options
RSYNC_OPTS=( -avh --info=stats2 --progress )
# Personal environments stay in /data-ciber (they are not copied to scratch)
RSYNC_OPTS+=( --exclude='ANALYSIS/06-software-management/micromamba/' --exclude='ANALYSIS/06-software-management/bioenv/' )
# scratch->data: temporary/heavy items stay out of /data-ciber by default
if [[ "$MODE" == "scratch->data" ]]; then
  RSYNC_OPTS+=( --exclude='work/' --exclude='.nextflow*' --exclude='apptainer_*/' --exclude='TMP/' )
fi
if (( DRY_RUN )); then RSYNC_OPTS+=( --dry-run ); fi

echo "Mode: $MODE"
echo "Source:      $SRC"
echo "Destination: $DST"

if (( USE_SRUN )); then
  echo "Runner:      srun (${SRUN_PART}, ${SRUN_TIME}, ${SRUN_CPUS} CPU, ${SRUN_MEM} RAM)"
else
  echo "Runner:      inside current allocation (job ${SLURM_JOB_ID:-unknown})"
fi

# Run mkdir and rsync on a compute node
echo "Creating destination on compute node: $DST"
run_compute mkdir -p -- "$DST"

if (( USE_SRUN )); then
  echo "Running rsync on compute node..."
else
  echo "Running rsync within existing allocation..."
fi
run_compute rsync "${RSYNC_OPTS[@]}" -- "$SRC" "$DST"

echo "Done."
