#!/usr/bin/zsh
################################################################################
# TRIA Training - Single H100 GPU, 24 hours
# Usage: sbatch tria_train.sh
################################################################################

#SBATCH --job-name=tria_train
#SBATCH --partition=c23g
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=24
#SBATCH --gres=gpu:1
#SBATCH --time=24:00:00
#SBATCH --output=/work/ebi00860/tria_runs/slurm-%j.out

set -euo pipefail

echo "=== TRIA Training Job ==="
echo "Job ID: $SLURM_JOB_ID"
echo "Node: $(hostname)"
echo "GPU: $(nvidia-smi --query-gpu=name --format=csv,noheader)"
echo "Start time: $(date)"
echo ""

# 저장 디렉토리 생성
mkdir -p /work/ebi00860/tria_runs

# Conda 환경 활성화
source /home/ebi00860/miniforge3/etc/profile.d/conda.sh
conda activate tria

cd /home/ebi00860/git/tria

# WandB offline mode (계산노드 네트워크 제한)
export WANDB_MODE=offline
export WANDB_DIR=/work/ebi00860/tria_runs
export WANDB_PROJECT=tria

# 학습 시작
python scripts/train.py --args.load conf/exp/small_musdb_2b.yml

echo ""
echo "=== Training completed ==="
echo "End time: $(date)"
echo ""
echo "To sync WandB logs:"
echo "  wandb sync /work/ebi00860/tria_runs/wandb/offline-run-*"

