#!/bin/bash
# Build the Slint demo image for the NXP i.MX95 19x19 LPDDR5 EVK. See
# imx-common.sh.
set -euo pipefail

MACHINE="${MACHINE:-imx95-19x19-lpddr5-evk}"
BOARD_DESC="i.MX95 EVK"
IMX_DOWNLOAD_MODE="Put the i.MX95 19x19 EVK into serial-download mode -- switch SW4:
         D1=ON  D2=OFF  D3=OFF  D4=OFF"
IMX_DISPLAY_NOTES="On the i.MX95 19x19 EVK, HDMI is provided through an add-on bridge, each with
its own device tree -- list the exact names with 'ls mmc 1:1' in U-Boot (or
'ls /boot' on the running board):
  ...-it6263-lvds0.dtb   LVDS0 -> HDMI (IMX-LVDS-HDMI)
  ...-adv7535-...dtb     MIPI-DSI -> HDMI (IMX-MIPI-HDMI)"

# shellcheck source=scripts/demo-images/imx-common.sh
. "$(dirname "${BASH_SOURCE[0]}")/imx-common.sh"
