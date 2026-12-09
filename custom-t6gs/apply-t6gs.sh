#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 /path/to/source"
  exit 1
}

if [ $# -ne 1 ]; then
  usage
fi

ROOT="$1"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

MK_FILE="$ROOT/target/linux/ramips/image/mt7621.mk"
DTS_SRC="$REPO_ROOT/mt7621_qihoo_360t6gs.dts"
DTS_DST="$ROOT/target/linux/ramips/dts/mt7621_qihoo_360t6gs.dts"

RECOVERY_DTS_SRC="$REPO_ROOT/mt7621_qihoo_360t6gs-recovery.dts"
RECOVERY_DTS_DST="$ROOT/target/linux/ramips/dts/mt7621_qihoo_360t6gs-recovery.dts"

if [ ! -f "$MK_FILE" ]; then
  echo "Missing file: $MK_FILE"
  exit 1
fi

if [ ! -f "$DTS_SRC" ]; then
  echo "Missing file: $DTS_SRC"
  exit 1
fi

# حزم الجهاز الأساسية + دعم Mesh / VLAN / EoIP / Argon (بدون حزم ثقيلة أو غير ضرورية)
PKGS="kmod-mt7915-firmware wpad-mesh-mbedtls ip-full kmod-8021q kmod-br-netfilter ethtool eoip kmod-tun libpthread lldpd luci-app-lldpd luci luci-app-sqm luci-app-ttyd luci-theme-argon luci-i18n-base-ar"

cp "$DTS_SRC" "$DTS_DST"
echo "Copied DTS: $DTS_SRC -> $DTS_DST"

if [ -f "$RECOVERY_DTS_SRC" ]; then
  cp "$RECOVERY_DTS_SRC" "$RECOVERY_DTS_DST"
  echo "Copied Recovery DTS: $RECOVERY_DTS_SRC -> $RECOVERY_DTS_DST"
fi

tmp_file="$(mktemp)"
awk -v pkgs="$PKGS" '
function emit() {
  print "define Device/qihoo_360t6gs"
  print "  $(Device/nand)"
  print "  $(Device/uimage-lzma-loader)"
  print "  DEVICE_VENDOR := Qihoo"
  print "  DEVICE_MODEL := 360T6GS"
  print "  KERNEL_SIZE := 4096k"
  print "  IMAGE_SIZE := 121520k"
  print "  IMAGES += firmware.bin"
  print "  IMAGE/firmware.bin := append-kernel | pad-to $$(KERNEL_SIZE) | append-ubi | check-size"
  print "  DEVICE_PACKAGES := " pkgs
  print "endef"
  print "TARGET_DEVICES += qihoo_360t6gs"
}
BEGIN { inblock=0; seen=0 }
/^define Device\/qihoo_360t6gs$/ {
  inblock=1
  seen=1
  emit()
  next
}
inblock && /^TARGET_DEVICES \+= qihoo_360t6gs$/ {
  inblock=0
  next
}
inblock { next }
{ print }
END {
  if (seen == 0) {
    print ""
    emit()
  }
}
' "$MK_FILE" > "$tmp_file"
mv "$tmp_file" "$MK_FILE"
echo "Updated Device/qihoo_360t6gs in: $MK_FILE"

PLATFORM_FILE="$ROOT/target/linux/ramips/mt7621/base-files/lib/upgrade/platform.sh"

if [ -f "$PLATFORM_FILE" ]; then
  tmp_file="$(mktemp)"
  awk '
  function emit_case() {
    print "\tqihoo,360t6gs)"
    print "\t\tCI_UBIPART=\"ubi\""
    print "\t\tCI_KERNPART=\"kernel\""
    print "\t\tnand_do_upgrade \"$1\""
    print "\t\t;;"
  }
  BEGIN { in_case=0; replaced=0; have_prev=0 }
  /^[[:space:]]*qihoo,360t6gs\)/ {
    if (have_prev) print prev
    have_prev=0
    emit_case()
    in_case=1
    replaced=1
    next
  }
  in_case == 1 {
    if ($0 ~ /^[[:space:]]*;;[[:space:]]*$/) {
      in_case=0
    }
    next
  }
  /^[[:space:]]*default_do_upgrade "\$1"$/ && prev ~ /^[[:space:]]*\*\)$/ && replaced == 0 {
    emit_case()
    if (have_prev) print prev
    print
    have_prev=0
    replaced=1
    next
  }
  { if (have_prev) print prev; prev=$0; have_prev=1 }
  END { if (have_prev) print prev }
  ' "$PLATFORM_FILE" > "$tmp_file"
  mv "$tmp_file" "$PLATFORM_FILE"
  echo "Patched platform.sh: qihoo,360t6gs -> nand_do_upgrade (CI_UBIPART=ubi, CI_KERNPART=kernel)"
else
  echo "Warning: $PLATFORM_FILE not found, skipped"
fi

# إلحاق ضبط الحزم واللغات ومنع التعارضات في .config إن كان موجوداً
if [ -f "$ROOT/.config" ]; then
  cat >> "$ROOT/.config" <<'EOF'
CONFIG_PACKAGE_wpad-mesh-mbedtls=y
# CONFIG_PACKAGE_wpad-openssl is not set
# CONFIG_PACKAGE_wpad-basic is not set
# CONFIG_PACKAGE_wpad-basic-wolfssl is not set
# CONFIG_PACKAGE_wpad-basic-mbedtls is not set
# CONFIG_PACKAGE_wpad-mini is not set
# CONFIG_PACKAGE_wpad-mini-mbedtls is not set
# CONFIG_PACKAGE_wpad-mini-wolfssl is not set
# CONFIG_PACKAGE_wpad-mesh-wolfssl is not set
# CONFIG_PACKAGE_wpad-wolfssl is not set

CONFIG_PACKAGE_eoip=y
CONFIG_PACKAGE_kmod-tun=y
CONFIG_PACKAGE_libpthread=y
CONFIG_PACKAGE_ip-full=y
CONFIG_PACKAGE_kmod-8021q=y
CONFIG_PACKAGE_kmod-br-netfilter=y
CONFIG_PACKAGE_ethtool=y
CONFIG_PACKAGE_lldpd=y
CONFIG_PACKAGE_luci-app-lldpd=y

CONFIG_PACKAGE_luci=y
# CONFIG_PACKAGE_luci-light is not set
CONFIG_PACKAGE_luci-theme-argon=y
CONFIG_LUCI_LANG_en=y
CONFIG_PACKAGE_luci-i18n-base-ar=y
# CONFIG_LUCI_LANG_zh_Hans is not set
# CONFIG_LUCI_LANG_zh_cn is not set

CONFIG_PACKAGE_kmod-nf-flow=y
# CONFIG_PACKAGE_kmod-ipt-offload is not set
EOF
fi

echo "Applied NAND patch + AP/VLAN/Mesh/EoIP/Argon config to: $ROOT"
