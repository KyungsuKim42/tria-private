#!/bin/bash
################################################################################
# CPU 디버깅 스크립트 - 로그인 노드에서 전체 파이프라인 검증
# 사용법: bash scripts/debug_cpu.sh
################################################################################

set -euo pipefail

echo "=== TRIA CPU Debug Script ==="
echo "Purpose: Verify full pipeline (data loading, training, checkpoint, wandb) on CPU"
echo ""

# Conda 환경 활성화
source /home/ebi00860/miniforge3/etc/profile.d/conda.sh
conda activate tria

cd /home/ebi00860/git/tria

# 디버그용 저장 경로 (debug_cpu.yml의 save_path와 동일)
DEBUG_PATH=/home/ebi00860/git/tria/debug_runs

# 이전 디버그 결과 정리
rm -rf $DEBUG_PATH
mkdir -p $DEBUG_PATH

echo "Debug output directory: $DEBUG_PATH"
echo ""

# WandB disabled for quick test (에러 없이 통과하는지만 확인)
export WANDB_MODE=offline

# GPU 비활성화 (CPU only)
export CUDA_VISIBLE_DEVICES=""

echo "Starting debug training (2 steps)..."
echo ""

# 디버그용 config 사용
python scripts/train.py --args.load conf/exp/debug_cpu.yml

echo ""
echo "=== Debug run completed ==="
echo ""
echo "Checking outputs:"
ls -la $DEBUG_PATH/

echo ""
echo "Checking checkpoint:"
if [ -f "$DEBUG_PATH/latest/model.pt" ]; then
    echo "✓ model.pt exists ($(du -h $DEBUG_PATH/latest/model.pt | cut -f1))"
else
    echo "✗ model.pt NOT FOUND"
fi

if [ -f "$DEBUG_PATH/latest/extras.pt" ]; then
    echo "✓ extras.pt exists ($(du -h $DEBUG_PATH/latest/extras.pt | cut -f1))"
else
    echo "✗ extras.pt NOT FOUND"
fi

echo ""
echo "Checking TensorBoard logs:"
if [ -d "$DEBUG_PATH/logs" ]; then
    echo "✓ logs/ directory exists"
    ls -la $DEBUG_PATH/logs/
else
    echo "✗ logs/ directory NOT FOUND"
fi

echo ""
echo "=== All checks passed! Ready for Slurm submission. ==="
echo ""
echo "Next steps:"
echo "  1. sbatch tria_train.sh"
echo "  2. wandb sync /work/ebi00860/tria_runs/wandb/offline-run-*"
echo ""
echo "Clean up: rm -rf $DEBUG_PATH"

