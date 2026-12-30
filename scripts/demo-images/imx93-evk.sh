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
IMX_DISPLAY_NOTES="On the i.MX93 11x11 EVK, the default device tree outputs to HDMI through NXP's
IMX-MIPI-HDMI adapter, which is sold separately and plugs into the MIPI-DSI
connector (J701). Nothing needs selecting for it. Connect the adapter and the
monitor before powering on: the launcher needs a display when it starts.

The optional panels each have their own device tree. HDMI is off while one of
them is selected:
  imx93-11x11-evk.dtb                      HDMI through IMX-MIPI-HDMI (default)
  imx93-11x11-evk-boe-wxga-lvds-panel.dtb  BOE WXGA panel on LVDS
  imx93-11x11-evk-rm67199.dtb              RM67199 panel on MIPI-DSI

HDMI carries no touch input: connect a USB mouse to use the demos."

# shellcheck source=scripts/demo-images/imx-common.sh
. "$(dirname "${BASH_SOURCE[0]}")/imx-common.sh"
