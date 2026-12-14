#!/usr/bin/env bash
set -Eeuo pipefail

# Run from the cloned TPD repository root after setting up the TPD environment.
# This reproduces the PAI-DSW unpaired inference settings used for the showcase.
CUDA_VISIBLE_DEVICES="${CUDA_VISIBLE_DEVICES:-0}" python scripts/inference.py \
  --config configs/inference/inference_VITONHD_unpaired.yaml \
  --ckpt checkpoints/release/TPD_240epochs.ckpt \
  --outdir inference_logs/VITONHD/TPD_240epochs_unpaired/ \
  --seed 321 \
  --batch_size 1 \
  --C 5 \
  --H 512 \
  --W 768

