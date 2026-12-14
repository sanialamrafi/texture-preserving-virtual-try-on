# Texture-Preserving Virtual Try-On on Alibaba Cloud PAI-DSW

This repository documents a cloud setup and unpaired inference reproduction of **Texture-Preserving Diffusion Models for High-Fidelity Virtual Try-On (TPD)**. The run used the released 240-epoch checkpoint and VITON-HD test data on an Alibaba Cloud PAI-DSW NVIDIA A10 instance.

> This is an inference reproduction using the authors’ pretrained model. It does not claim that I trained TPD or created VITON-HD.

## Repository layout

- `images/` — cropped person and target-garment input examples from the included VITON-HD inference grids.
- `outputs/` — the exported sample inference grids, including preparation views and generated results.
- `code/aliyun_pai_dsw_setup.sh` — PAI-DSW environment, repository, checkpoint, and dataset setup helper.
- `code/run_unpaired_inference.sh` — unpaired inference command configured for one GPU and batch size 1.

## Run on PAI-DSW

1. Create a Linux GPU instance with enough storage for the checkpoint and VITON-HD data.
2. Run `code/aliyun_pai_dsw_setup.sh` from the directory where the TPD checkout should be created. It clones the upstream implementation and prepares the Conda environment and expected data paths.
3. Place the released checkpoint at `TPD/checkpoints/release/TPD_240epochs.ckpt` and prepare VITON-HD under `TPD/datasets/VITONHD/`.
4. Activate the `TPD` Conda environment, change to the upstream TPD directory, then run `bash /path/to/code/run_unpaired_inference.sh`.

The recorded run used GPU `0`, batch size `1`, seed `321`, and image dimensions `512 × 768`. Cloud instance availability and package compatibility may require adjustments.

## Results

The files in `outputs/` are representative exported inference grids for a patterned garment, a polka-dot garment, and a white graphic tee. They show input/preparation and generated-result views from the run. They are qualitative examples and do not establish a benchmark or population-level performance.

| Patterned garment | Polka-dot garment | White graphic tee |
|---|---|---|
| ![Patterned garment inference grid](outputs/patterned-garment-inference-grid.jpg) | ![Polka-dot garment inference grid](outputs/polka-dot-garment-inference-grid.jpg) | ![White tee inference grid](outputs/white-tee-inference-grid.jpg) |

The separate person and garment input examples are in `images/`; the grids are kept in `outputs/`.

## Upstream sources and attribution

- TPD implementation and model: [Gal4way/TPD](https://github.com/Gal4way/TPD), CVPR 2024 paper, “Texture-Preserving Diffusion Models for High-Fidelity Virtual Try-On.” This repository does not redistribute the upstream model code or checkpoint.
- VITON-HD data: [shadow2496/VITON-HD](https://github.com/shadow2496/VITON-HD). The input crops and result grids are derived from its test data and are included for a non-commercial research showcase with attribution. This repository does not redistribute the full dataset.

The TPD implementation, pretrained checkpoint, and dataset retain their upstream terms. Check those terms before reuse, especially for commercial use. The setup helper and inference wrapper here describe the PAI-DSW workflow; they do not relicense upstream materials.

