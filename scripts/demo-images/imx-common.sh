#!/bin/bash
# Shared build for the Slint demo images on NXP's i.MX evaluation kits. A
# per-board wrapper (e.g. imx95-evk.sh) sets the board, then sources this file.
# The BSP ships as an NXP `repo` manifest; we pin a stable imx-linux-scarthgap
# release.
#
# Set by the wrapper:
#   MACHINE            - Yocto machine
#   BOARD_DESC         - board name for the README
#   IMX_DOWNLOAD_MODE  - README step: how to enter serial-download mode
#   IMX_DISPLAY_NOTES  - README text: the display outputs and their device trees
#
# Env overrides: IMX_MANIFEST_BRANCH (imx-linux-scarthgap), IMX_MANIFEST_FILE
# (imx-6.6.52-2.2.2.xml), DISTRO, IMAGE, WORK_ROOT, ARTIFACT_DIR, SSTATE_DIR.
set -euo pipefail

: "${MACHINE:?set by the caller, e.g. imx95-19x19-lpddr5-evk}"
: "${BOARD_DESC:?}" "${IMX_DOWNLOAD_MODE:?}" "${IMX_DISPLAY_NOTES:?}"
IMX_MANIFEST_BRANCH="${IMX_MANIFEST_BRANCH:-imx-linux-scarthgap}"
IMX_MANIFEST_FILE="${IMX_MANIFEST_FILE:-imx-6.6.52-2.2.2.xml}"
DISTRO="${DISTRO:-fsl-imx-wayland}"
IMAGE="${IMAGE:-imx-image-slint-demos}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
META_SLINT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
# shellcheck source=scripts/demo-images/common.sh
. "$SCRIPT_DIR/common.sh"

WORK_ROOT="${WORK_ROOT:-$PWD}"
ARTIFACT_DIR="${ARTIFACT_DIR:-$WORK_ROOT/artifacts-$MACHINE}"
export ARTIFACT_DIR
mkdir -p "$WORK_ROOT"
cd "$WORK_ROOT"

slint_demo_ensure_git_identity
slint_demo_ensure_repo_tool

# Fetch the NXP i.MX BSP via repo.
repo init -u https://github.com/nxp-imx/imx-manifest \
    -b "$IMX_MANIFEST_BRANCH" -m "$IMX_MANIFEST_FILE" --no-clone-bundle
repo sync -j"$(nproc)" --no-clone-bundle

# imx-setup-release.sh touches unset vars / returns non-zero, so relax strict
# mode; EULA=1 accepts the NXP license non-interactively. It
# keeps the machine of an existing build directory, so use one for each machine.
# Leaves us in that directory.
set +eu
EULA=1 MACHINE="$MACHINE" DISTRO="$DISTRO" source ./imx-setup-release.sh -b "build-$MACHINE"
set -eu

# Add meta-clang, meta-rust-bin and meta-slint. The BSP already ships meta-clang;
# only add ours if not, to avoid a duplicate layer.
META_CLANG_DIR="$WORK_ROOT/sources/meta-clang"
if ! bitbake-layers show-layers 2>/dev/null | grep -Fq "/meta-clang"; then
    if [ ! -d "$META_CLANG_DIR" ]; then
        git clone -b scarthgap https://github.com/kraj/meta-clang.git "$META_CLANG_DIR"
    fi
    bitbake-layers add-layer "$META_CLANG_DIR"
else
    echo "meta-clang already provided by the BSP, skipping"
fi

META_RUST_BIN_DIR="$WORK_ROOT/sources/meta-rust-bin"
if ! bitbake-layers show-layers 2>/dev/null | grep -Fq "/meta-rust-bin"; then
    if [ ! -d "$META_RUST_BIN_DIR" ]; then
        git clone https://github.com/rust-embedded/meta-rust-bin.git "$META_RUST_BIN_DIR"
    fi
    bitbake-layers add-layer "$META_RUST_BIN_DIR"
else
    echo "meta-rust-bin already provided by the BSP, skipping"
fi

slint_demo_add_layer_if_missing "$META_SLINT_DIR"

slint_demo_configure_local_conf conf/local.conf

bitbake "$IMAGE"

# Ship the compressed image + its block map (bmaptool flashes the .wic.zst via
# the .bmap). Match by extension (OE adds a ".rootfs" infix); regular files only,
# so OE's symlinks don't duplicate the image.
DEPLOY="tmp/deploy/images/$MACHINE"
mapfile -t SLINT_DEMO_IMAGES < <(
    find "$DEPLOY" -maxdepth 1 -type f \( -name '*.wic.zst' -o -name '*.wic.bmap' \) | sort
)
slint_demo_collect_artifacts "${SLINT_DEMO_IMAGES[@]}"

# Flashing bundle: the boot binary for UUU (eMMC over USB) alongside the image,
# plus a README covering SD, UUU and picking the display device tree.
BOOTLOADER="$(find "$DEPLOY" -maxdepth 1 -type f -name 'imx-boot-*flash_all' | sort | head -n1 || true)"
if [ -z "$BOOTLOADER" ]; then
    BOOTLOADER="$(find "$DEPLOY" -maxdepth 1 -type f -name 'imx-boot-*sd.bin*' | sort | head -n1 || true)"
fi
if [ -n "$BOOTLOADER" ]; then
    cp -L "$BOOTLOADER" "$ARTIFACT_DIR/imx-boot-flash_all"
    IMG_NAME="$(basename "$(find "$ARTIFACT_DIR" -maxdepth 1 -name '*.wic.zst' | sort | head -n1)")"
    BMAP_NAME="$(basename "$(find "$ARTIFACT_DIR" -maxdepth 1 -name '*.wic.bmap' | sort | head -n1)")"
    WIC_NAME="${IMG_NAME%.zst}"
    title="Flashing the $BOARD_DESC Slint demo image"
    rule="${title//?/=}"
    cat > "$ARTIFACT_DIR/README.txt" <<EOF
$title
$rule

This bundle contains:
  $IMG_NAME   the demo image (compressed raw disk image)
  $BMAP_NAME  block map, for flashing with bmaptool
  imx-boot-flash_all             the i.MX boot binary, for flashing via UUU
  README.txt                     this file

The image boots into the Slint demo on the display.

Option A -- SD card
-------------------
Write $IMG_NAME to an SD/microSD card:
  * bmaptool:
      bmaptool copy --bmap $BMAP_NAME $IMG_NAME /dev/sdX
  * or decompress + dd:
      zstd -d $IMG_NAME -o $WIC_NAME
      sudo dd if=$WIC_NAME of=/dev/sdX bs=4M conv=fsync status=progress
Set the board to boot from the SD card and power on. (Replace /dev/sdX with
your card device.)

Option B -- on-board eMMC via UUU (USB)
---------------------------------------
Program the eMMC over USB with NXP's Universal Update Utility (UUU), version
1.5.220 or newer (https://github.com/nxp-imx/mfgtools/releases):
  1. $IMX_DOWNLOAD_MODE
  2. Connect the board's USB-C download port to the host and power on.
  3. Program the bootloader and image to eMMC (UUU decompresses the .zst):
         uuu -b emmc_all imx-boot-flash_all $IMG_NAME
  4. Power off, return the boot switches to the normal boot-from-eMMC position, power on.

Display output (device tree)
----------------------------
Which display output works is decided by the selected device tree (the boot
partition ships several). If the screen stays blank, or you want a different
display path, select the matching device tree at the U-Boot prompt:
  1. Interrupt U-Boot during the boot countdown (press a key).
  2. Select the device tree, save, and reboot:
         setenv fdtfile <dtb-file>
         saveenv
         reset
$IMX_DISPLAY_NOTES

See the i.MX Linux User's Guide (UG10163) for details:
https://www.nxp.com/docs/en/user-guide/UG10163.pdf
EOF
    echo "Added flashing files: $(basename "$BOOTLOADER") -> imx-boot-flash_all, README.txt"
else
    echo "warning: no imx-boot bootloader found under $DEPLOY; skipping flashing files" >&2
fi
