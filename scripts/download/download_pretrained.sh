#!/usr/bin/env bash
set -euo pipefail

# Download pretrained assets needed by this repo *without* relying on Git LFS.
#
# Why: The upstream TRIA repo stores several .pt files in Git LFS, but GitHub can
# block downloads if the repository exceeds its LFS quota. In that case, `git lfs pull`
# returns HTTP 403 and you will not be able to fetch the files from that remote.
#
# This script focuses on the one file required for *training/inference to run*:
# the DAC tokenizer checkpoint expected at:
#   pretrained/tokenizer/dac/dac_44.1kHz_7.7kbps.pt
#
# The DAC weights are downloaded from descriptinc/descript-audio-codec releases.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PRETRAINED_DIR="${ROOT_DIR}/pretrained"
TOKENIZER_DIR="${PRETRAINED_DIR}/tokenizer/dac"
TARGET_CKPT="${TOKENIZER_DIR}/dac_44.1kHz_7.7kbps.pt"

mkdir -p "${TOKENIZER_DIR}"

if [[ -f "${TARGET_CKPT}" ]]; then
  echo "[download_pretrained] OK: ${TARGET_CKPT} already exists"
  exit 0
fi

TMP_BASE="${TMPDIR:-${PRETRAINED_DIR}/.tmp}"
mkdir -p "${TMP_BASE}"
TMP="$(mktemp -d -p "${TMP_BASE}")"
trap 'rm -rf "${TMP}"' EXIT

SRC_URL="https://github.com/descriptinc/descript-audio-codec/releases/download/0.0.1/weights.pth"
SRC_PTH="${TMP}/dac_weights.pth"

echo "[download_pretrained] Downloading DAC checkpoint (~292MB) ..."
if command -v curl >/dev/null 2>&1; then
  curl -L --fail --retry 3 --retry-delay 2 -o "${SRC_PTH}" "${SRC_URL}"
elif command -v wget >/dev/null 2>&1; then
  wget -O "${SRC_PTH}" "${SRC_URL}"
else
  echo "[download_pretrained] ERROR: neither 'curl' nor 'wget' is available" >&2
  exit 2
fi

echo "[download_pretrained] Converting to TRIA-compatible state_dict at ${TARGET_CKPT} ..."
python - <<PY
from pathlib import Path
import torch

src = Path("${SRC_PTH}")
dst = Path("${TARGET_CKPT}")

obj = torch.load(src, map_location="cpu")

# Common patterns across checkpoints
state = None
if isinstance(obj, dict):
    for k in ("state_dict", "model_state_dict", "model", "generator", "net"):
        v = obj.get(k)
        if isinstance(v, dict) and v:
            state = v
            break
    if state is None and all(isinstance(k, str) for k in obj.keys()):
        # Might already be a raw state_dict
        state = obj

if state is None or not isinstance(state, dict) or len(state) == 0:
    raise RuntimeError(f"Unrecognized checkpoint format in {src}")

dst.parent.mkdir(parents=True, exist_ok=True)
torch.save(state, dst)
print("wrote", dst)
PY

echo "[download_pretrained] Done."
