#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
recipe=$(realpath "$(dirname "$0")/../devices/rd03v2")
cd "${1:?missing OpenWrt directory}"
fail() { printf '%s\n' "$*" >&2; exit 1; }
while read -r setting; do
    [[ $setting == CONFIG_* ]] || continue
    grep -Fxq "$setting" .config || fail "Dropped config: $setting"
done < "$recipe/config.diff"
if grep -E '^CONFIG_(FEED_nss|ATH11K_NSS_MESH_SUPPORT|PACKAGE_(luci-app-nss.*|.*amneziawg.*|sqm-scripts.*|iperf3|i2c-tools))=y$' .config; then
    fail 'Unexpected package, feature or repository'
fi
if grep -Eq '1296000000|opp-1296' target/linux/qualcommax/patches-6.18/*ipq5018*.patch; then
    fail 'Unexpected IPQ5018 boost operating point'
fi
[[ ${2:-} == images ]] || exit 0
shopt -s nullglob
cd bin/targets/qualcommax/ipq50xx
manifest=(*.manifest)
[[ ${#manifest[@]} == 1 ]] || fail 'Expected a single device manifest'
for suffix in sysupgrade.bin initramfs-factory.ubi; do
    images=(*xiaomi_mi-router-ax3000t-v2*"$suffix")
    [[ ${#images[@]} == 1 && -s ${images[0]} ]] || fail "Missing or ambiguous $suffix"
done
for pkg in luci wpad-basic-mbedtls nss-tools-dwmac nss-firmware-ipq50xx kmod-qca-nss-drv kmod-qca-nss-ecm kmod-qca-dsa-nss kmod-qca-dwmac-nss kmod-ath11k-ahb ath11k-firmware-ipq5018-qcn6122 ipq-wifi-xiaomi_mi-router-ax3000t-v2; do
    grep -q "^$pkg " "$manifest" || fail "Missing package: $pkg"
done
if grep -E '^(luci-app-nss[^ ]*|[^ ]*amneziawg[^ ]*|sqm-scripts[^ ]*|iperf3|i2c-tools) ' "$manifest"; then
    fail 'Unexpected package in firmware'
fi
