#!/usr/bin/env bash
set -euo pipefail

# Periodically sync WandB offline runs to the WandB server.
# Run this on a login node.
#
# Usage:
#   bash scripts/wandb_sync_loop.sh
# Optional env vars:
#   WANDB_SYNC_DIR=/work/ebi00860/tria_runs/wandb
#   WANDB_SYNC_GLOB="offline-run-*"
#   WANDB_SYNC_INTERVAL=300   # seconds
#   WANDB_SYNC_LOG=/work/ebi00860/tria_runs/wandb_sync.log
#   CONDA_ENV=tria
#   CONDA_SH=/home/ebi00860/miniforge3/etc/profile.d/conda.sh

WANDB_SYNC_DIR="${WANDB_SYNC_DIR:-/work/ebi00860/tria_runs/wandb}"
WANDB_SYNC_GLOB="${WANDB_SYNC_GLOB:-offline-run-*}"
WANDB_SYNC_INTERVAL="${WANDB_SYNC_INTERVAL:-300}"
WANDB_SYNC_LOG="${WANDB_SYNC_LOG:-/work/ebi00860/tria_runs/wandb_sync.log}"

CONDA_ENV="${CONDA_ENV:-tria}"
CONDA_SH="${CONDA_SH:-/home/ebi00860/miniforge3/etc/profile.d/conda.sh}"

mkdir -p "$(dirname "$WANDB_SYNC_LOG")"

if [[ -f "$CONDA_SH" ]]; then
  # shellcheck source=/dev/null
  source "$CONDA_SH"
  conda activate "$CONDA_ENV" >/dev/null 2>&1 || true
fi

echo "[wandb_sync_loop] start $(date) dir=$WANDB_SYNC_DIR interval=${WANDB_SYNC_INTERVAL}s" | tee -a "$WANDB_SYNC_LOG"

while true; do
  ts="$(date '+%F %T')"
  if [[ -d "$WANDB_SYNC_DIR" ]]; then
    # Sync each run directory to avoid glob expansion issues when empty.
    shopt -s nullglob
    runs=("$WANDB_SYNC_DIR"/$WANDB_SYNC_GLOB)
    shopt -u nullglob

    if [[ ${#runs[@]} -eq 0 ]]; then
      echo "[$ts] no runs found in $WANDB_SYNC_DIR ($WANDB_SYNC_GLOB)" | tee -a "$WANDB_SYNC_LOG"
    else
      for run_dir in "${runs[@]}"; do
        echo "[$ts] syncing: $run_dir" | tee -a "$WANDB_SYNC_LOG"
        # Don't crash the loop on transient failures.
        wandb sync "$run_dir" >>"$WANDB_SYNC_LOG" 2>&1 || true
      done
    fi
  else
    echo "[$ts] missing dir: $WANDB_SYNC_DIR" | tee -a "$WANDB_SYNC_LOG"
  fi

  sleep "$WANDB_SYNC_INTERVAL"
done


