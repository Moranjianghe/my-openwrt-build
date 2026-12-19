#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
root=$(realpath "$(dirname "$0")/..")
r=$root/devices/rd03v2-v25.12.5
mode=${1:-build}
case $mode in configure|build) ;; *) exit 2;; esac
mkdir -p "$root/work"
w=$(mktemp -d "$root/work/rd03v2-v25.12.5.XXXXXXXX")
printf 'Workspace: %s\n' "$w"
while read -r name repo rev; do
    [[ $rev =~ ^[0-9a-f]{40}$ ]]
    if [[ $name == boards ]]; then
        mkdir "$w/boards"
        while read -r digest file; do
            curl -fsSL --retry 3 "https://raw.githubusercontent.com/$repo/$rev/files/package/firmware/ipq-wifi/files/$file" -o "$w/boards/$file"
        done < "$r/boards.sha256"
        (cd "$w/boards" && sha256sum -c "$r/boards.sha256")
    else
        git init -q "$w/$name"
        git -C "$w/$name" fetch --depth=1 --no-tags "https://github.com/$repo.git" "$rev"
        git -C "$w/$name" checkout -q --detach "$rev"
        test "$(git -C "$w/$name" rev-parse HEAD)" = "$rev"
    fi
done < "$r/sources.lock"
cd "$w/openwrt"
git apply --whitespace=nowarn "$r/openwrt.patch"
git -C "$w/nss_packages" apply --whitespace=nowarn "$r/nss.patch"
install -Dm644 -t package/firmware/ipq-wifi/files "$w/boards/"*
for feed in packages luci nss_packages; do
    printf 'src-link %s %s\n' "$feed" "$w/$feed"
done > feeds.conf
./scripts/feeds update -a
./scripts/feeds install qca-nss-drv qca-nss-clients qca-nss-ecm nss-firmware luci
cp "$r/config.diff" .config
make defconfig
for sym in ATH11K_NSS_SUPPORT NSS_DRV_WIFIOFFLOAD_ENABLE NSS_DRV_WIFI_EXT_VDEV_ENABLE NSS_FIRMWARE_VERSION_12_5 NSS_MEM_PROFILE_LOW PACKAGE_luci; do
    grep -Fxq "CONFIG_$sym=y" .config || { echo "Missing CONFIG_$sym" >&2; exit 1; }
done
if grep -Eq '^CONFIG_(ATH11K_NSS_MESH_SUPPORT|NSS_DRV_WIFI_MESH_ENABLE|PACKAGE_MAC80211_MESH|PACKAGE_kmod-qca-nss-drv-wifi-meshmgr|ATH_USER_REGD|PACKAGE_kmod-nfc|PACKAGE_watchdog)=[ym]' .config; then
    echo 'Unexpected feature enabled' >&2; exit 1
fi
[[ $mode == build ]] || exit 0
make -j"${JOBS:-$(nproc)}" world
printf 'Images: %s/bin/targets/qualcommax/ipq50xx\n' "$PWD"
