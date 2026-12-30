#!/bin/bash
# Build the Slint demo image for the NXP i.MX93 11x11 LPDDR4X EVK. See
# imx-common.sh.
#
# The i.MX93 has no 3D GPU. Slint's Skia renderer still builds with GL (it always
# links it), yet renders in software at runtime: the slint-launcher bbappend and
# the image recipe in dynamic-layers/meta-freescale-distro select
# SLINT_BACKEND=linuxkms-skia-software for this SoC.
set -euo pipefail

MACHINE="${MACHINE:-imx93-11x11-lpddr4x-evk}"
BOARD_DESC="i.MX93 EVK"
IMX_DOWNLOAD_MODE="Put the i.MX93 11x11 EVK into serial-download mode with its boot switches,
     see https://www.nxp.com/document/guide/getting-started-with-the-i-mx93-evk:GS-IMX93EVK"
IMX_DISPLAY_NOTES="List the exact names with 'ls mmc 1:1' in U-Boot (or 'ls /boot' on the running
board). For example:
  ...-boe-wxga-lvds-panel.dtb  BOE WXGA panel on LVDS"

# shellcheck source=scripts/demo-images/imx-common.sh
. "$(dirname "${BASH_SOURCE[0]}")/imx-common.sh"
