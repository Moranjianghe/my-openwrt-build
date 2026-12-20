#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
root=$(realpath "$(dirname "$0")/..")
mode=${1:-build}
case $mode in configure|build) ;; *) echo "Usage: $0 [configure|build]" >&2; exit 2;; esac
mkdir -p "$root/work"
w=$(mktemp -d "$root/work/rd03v2-adcds.XXXXXXXX")
printf 'Workspace: %s\n' "$w"

legacy=$root/work/port-25.12
cache=$root/work/adcds-cache
mkdir -p "$cache"
checkout() {
    local dir=$1 repo=$2 rev=$3 prior=$4 src attempt
    local store=$cache/${repo//\//-}.git
    [[ $rev =~ ^[0-9a-f]{40}$ ]]
    src=$store
    if [[ -d $prior/.git ]] && git -C "$prior" cat-file -e "$rev^{commit}" 2>/dev/null; then
        src=$prior
    elif ! git --git-dir="$store" cat-file -e "$rev^{commit}" 2>/dev/null; then
        git init -q --bare "$store"
        for attempt in 1 2 3; do
            if git --git-dir="$store" fetch --depth=1 --no-tags "https://github.com/$repo.git" "$rev:refs/heads/pin-$rev"; then
                break
            fi
            if [[ $attempt == 3 ]]; then return 1; fi
        done
    fi
    printf 'Using %s at %s\n' "$src" "$rev"
    git init -q "$w/$dir"
    git -C "$w/$dir" fetch -q --depth=1 --no-tags "$src" "$rev"
    git -C "$w/$dir" checkout -q --detach "$rev"
    test "$(git -C "$w/$dir" rev-parse HEAD)" = "$rev"
}
checkout port ADCDS/openwrt-xiaomi-ax3000t-rd03v2 47cb604e5ec938d359d47e7e2132b8897a5d1a68 "$legacy/reference"
checkout donor qosmio/openwrt-ipq 92a2d104145c8d265851c4b388a41bd8e9c21cd9 "$legacy/wifi-nss-donor"
checkout base openwrt/openwrt 25ee12629edcc38feffbd06255dd47840cd7af7e "$legacy/donor-25ee126-audit"

# Index independent checkouts: the port modifies NSS feed files during preparation.
while read -r name rev; do
    case $name in
        ''|'#'*) continue ;;
        packages|luci|routing|telephony|video) repo=openwrt/$name ;;
        sqm_scripts_nss) repo=qosmio/sqm-scripts-nss ;;
        amneziawg) repo=Slava-Shchipunov/awg-openwrt ;;
        *) printf 'Unknown feed: %s\n' "$name" >&2; exit 1 ;;
    esac
    checkout "base/feeds/$name" "$repo" "$rev" "$legacy/wifi-ap-25.12.5/feeds/$name"
done < "$w/port/feeds.lock"
checkout base/feeds/nss_packages qosmio/nss-packages 0d970dbf0185e3f53709bd803e8a466598023c57 "$legacy/wifi-ap-nss-feed"
if [[ $mode == build && -d $legacy/wifi-ap-25.12.5/dl ]]; then
    mkdir -p "$w/base/dl"
    cp -a --reflink=auto "$legacy/wifi-ap-25.12.5/dl/." "$w/base/dl/"
fi

cd "$w/port"
grep -Fxq './scripts/feeds update -a' build.sh
sed -i 's|^\./scripts/feeds update -a$|./scripts/feeds update -a -i|' build.sh
grep -Fxq 'git clone https://github.com/openwrt/openwrt' build.sh
sed -i 's|^git clone https://github.com/openwrt/openwrt$|mv ../base openwrt|' build.sh
unset PROFILE
export NSS=1 KMODS=1 WIFI_NSS_DONOR="$w/donor" SKIP_DIVERGENCE_CHECK=0
PREPARE_ONLY=1 bash build.sh
cd openwrt
for sym in ATH_USER_REGD ATH11K_NSS_SUPPORT ATH11K_NSS_MESH_SUPPORT NSS_DRV_WIFI_MESH_ENABLE \
    PACKAGE_MAC80211_MESH PACKAGE_kmod-qca-nss-drv-wifi-meshmgr NSS_FIRMWARE_VERSION_12_5 \
    PACKAGE_wpad-mbedtls PACKAGE_luci PACKAGE_i2c-tools PACKAGE_kmod-nft-tproxy \
    PACKAGE_kmod-tun PACKAGE_kmod-inet-diag PACKAGE_ethtool ALL_KMODS TARGET_ROOTFS_INITRAMFS; do
    grep -Fxq "CONFIG_$sym=y" .config || { echo "Missing CONFIG_$sym" >&2; exit 1; }
done
for service in nfc rd03v2-watchdog nss-bufpool; do
    test -x "target/linux/qualcommax/ipq50xx/base-files/etc/init.d/$service"
done
[[ $mode == build ]] || exit 0
make -j"${JOBS:-$(nproc)}" IGNORE_ERRORS='n m' BUILD_LOG=1
printf 'Images: %s/bin/targets/qualcommax/ipq50xx\n' "$PWD"
find logs -name error.txt -print
