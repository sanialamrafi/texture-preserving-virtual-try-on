#!/usr/bin/env bash
set -Eeuo pipefail

# TPD Aliyun/PAI-DSW setup helper.
# Run from the directory where you want the TPD folder to be created.

TPD_REPO_URL="${TPD_REPO_URL:-https://github.com/Gal4way/TPD.git}"
BASE_DIR="${TPD_BASE_DIR:-$PWD}"
TPD_DIR="${TPD_DIR:-$BASE_DIR/TPD}"
CONDA_DIR="${CONDA_DIR:-$HOME/miniconda3}"
CHECKPOINT_ID="${CHECKPOINT_ID:-1twsjZ0kQkyFdfLcw8EYmvQmsRIgqnI3o}"
DATASET_ID="${DATASET_ID:-1tLx8LRp-sxDp0EcYmYoV_vXdSc-jJ79w}"
DOWNLOAD_DATASET="${DOWNLOAD_DATASET:-0}"
RUN_INFERENCE="${RUN_INFERENCE:-0}"

log() {
  printf '\n==> %s\n' "$*"
}

need_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1"
    echo "Install it in the Aliyun image or choose an image that includes it."
    exit 1
  fi
}

log "Checking basic tools"
need_command git
need_command wget

if ! command -v unzip >/dev/null 2>&1; then
  echo "Warning: unzip is missing. Dataset extraction will be skipped unless unzip is installed."
fi

log "Installing or reusing Miniconda at $CONDA_DIR"
if [ ! -x "$CONDA_DIR/bin/conda" ]; then
  TMP_INSTALLER="/tmp/miniconda-install.sh"
  wget -O "$TMP_INSTALLER" https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-x86_64.sh
  bash "$TMP_INSTALLER" -b -p "$CONDA_DIR"
fi

# shellcheck disable=SC1091
source "$CONDA_DIR/etc/profile.d/conda.sh"

log "Cloning or updating TPD in $TPD_DIR"
mkdir -p "$BASE_DIR"
if [ -d "$TPD_DIR/.git" ]; then
  git -C "$TPD_DIR" pull --ff-only
else
  git clone "$TPD_REPO_URL" "$TPD_DIR"
fi

cd "$TPD_DIR"

log "Preparing Conda environment file"
grep -v '^prefix:' environment.yml > environment.aliyun.yml

if conda env list | awk '{print $1}' | grep -qx 'TPD'; then
  log "Conda env TPD already exists; leaving it in place"
else
  log "Creating Conda env TPD. This can take a long time."
  conda env create -f environment.aliyun.yml
fi

conda activate TPD

log "Patching commands/inference.sh for one free-trial GPU"
python - <<'PY'
from pathlib import Path
path = Path("commands/inference.sh")
text = path.read_text()
text = text.replace("CUDA_VISIBLE_DEVICES=1", "CUDA_VISIBLE_DEVICES=0")
text = text.replace("--batch_size 15", "--batch_size 1")
path.write_text(text)
PY

mkdir -p checkpoints/release datasets/VITONHD

log "Checking checkpoint"
CKPT="checkpoints/release/TPD_240epochs.ckpt"
if [ -s "$CKPT" ]; then
  echo "Checkpoint exists: $CKPT"
else
  echo "Checkpoint is missing. Trying Google Drive download with gdown..."
  if python -m gdown "$CHECKPOINT_ID" -O "$CKPT"; then
    echo "Downloaded checkpoint to $CKPT"
  else
    echo "Could not download checkpoint automatically."
    echo "Upload TPD_240epochs.ckpt to: $TPD_DIR/checkpoints/release/"
  fi
fi

log "Checking VITON-HD dataset"
VITON_DIR="datasets/VITONHD"
ZIP_PATH="$VITON_DIR/zalando-hd-resized.zip"
if [ -d "$VITON_DIR/test" ] && [ -d "$VITON_DIR/train" ]; then
  echo "Dataset folders already exist."
else
  if [ "$DOWNLOAD_DATASET" = "1" ] && [ ! -s "$ZIP_PATH" ]; then
    echo "Trying Google Drive dataset download. This is large and may fail because of Google quotas or regional access."
    python -m gdown "$DATASET_ID" -O "$ZIP_PATH" || true
  fi

  if [ -s "$ZIP_PATH" ] && command -v unzip >/dev/null 2>&1; then
    echo "Extracting $ZIP_PATH"
    unzip -q -o "$ZIP_PATH" -d "$VITON_DIR"
  fi
fi

if [ ! -d "$VITON_DIR/test" ] || [ ! -d "$VITON_DIR/train" ]; then
  echo "Dataset is not complete yet."
  echo "Upload/extract zalando-hd-resized.zip so these folders exist:"
  echo "  $TPD_DIR/datasets/VITONHD/test"
  echo "  $TPD_DIR/datasets/VITONHD/train"
else
  if [ ! -d "$VITON_DIR/validation" ]; then
    log "Creating validation folder from test"
    cp -r "$VITON_DIR/test" "$VITON_DIR/validation"
  fi
fi

log "Final verification"
python - <<'PY'
from pathlib import Path

required = [
    Path("checkpoints/release/TPD_240epochs.ckpt"),
    Path("datasets/VITONHD/test"),
    Path("datasets/VITONHD/train"),
    Path("datasets/VITONHD/validation"),
]

missing = [str(p) for p in required if not p.exists()]
if missing:
    print("Missing items:")
    for item in missing:
        print(f"  - {item}")
else:
    print("All required checkpoint/dataset paths exist.")
PY

if [ "$RUN_INFERENCE" = "1" ]; then
  log "Running inference"
  bash commands/inference.sh
  echo "Results should be under: $TPD_DIR/inference_logs/VITONHD"
else
  log "Setup script finished"
  echo "To run inference after checkpoint and dataset are present:"
  echo "  cd $TPD_DIR"
  echo "  source $CONDA_DIR/etc/profile.d/conda.sh"
  echo "  conda activate TPD"
  echo "  bash commands/inference.sh"
fi

