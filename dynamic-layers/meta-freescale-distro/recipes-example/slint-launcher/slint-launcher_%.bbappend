# The i.MX93 has no 3D GPU: run the launcher (and the demos it exec()s into, which
# inherit its environment) with Skia's software raster.
FILES:${PN} += "${systemd_unitdir}/system/slint-launcher.service.d"

do_install:append:mx93-nxp-bsp() {
  install -d ${D}${systemd_unitdir}/system/slint-launcher.service.d
  cat > ${D}${systemd_unitdir}/system/slint-launcher.service.d/10-software-renderer.conf <<'EOF'
[Service]
Environment=SLINT_BACKEND=linuxkms-skia-software
EOF
}
