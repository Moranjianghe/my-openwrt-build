#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
root=$(realpath "$(dirname "$0")/..")
recipe=$root/devices/rd03v2
mode=${1:-build}
case $mode in build|configure) ;; *) echo 'Usage: build.sh [configure|build]' >&2; exit 2 ;; esac
mkdir -p "$root/work"
work=$(mktemp -d "$root/work/rd03v2.XXXXXXXX")
printf 'Workspace: %s\n' "$work"
while read -r name repo rev; do
    [[ $rev =~ ^[0-9a-f]{40}$ ]]
    dest=$work/$name
    if [[ $name == boards ]]; then
        mkdir "$dest"
        while read -r hash file; do
            curl -fsSL --retry 3 "https://raw.githubusercontent.com/$repo/$rev/package/firmware/ipq-wifi/files/$file" -o "$dest/$file"
        done < "$recipe/boards.sha256"
        continue
    fi
    git init -q "$dest"
    git -C "$dest" fetch --depth=1 --no-tags "https://github.com/$repo.git" "$rev"
    git -C "$dest" checkout -q --detach "$rev"
    test "$(git -C "$dest" rev-parse HEAD)" = "$rev"
done < "$recipe/sources.lock"
"$root/scripts/prepare.sh" "$work"
[[ $mode == build ]] || exit 0
jobs=${JOBS:-$(nproc)}
tree=$work/openwrt
make -C "$tree" -j"$jobs" download
make -C "$tree" -j"$jobs" world
"$root/scripts/check.sh" "$tree" images
bin=$tree/bin/targets/qualcommax/ipq50xx
out=$work/artifacts
mkdir "$out"
cp "$bin"/*xiaomi_mi-router-ax3000t-v2*{sysupgrade.bin,initramfs-factory.ubi} "$bin"/*.manifest "$tree/.config" "$out/"
mv "$out/.config" "$out/config.full"
cp "$recipe"/{sources.lock,boards.sha256,config.diff} "$out/"
(cd "$recipe" && sha256sum patches/*.patch nss/*.patch nss/*/patches/*.patch) > "$out/patches.sha256"
(cd "$out" && sha256sum * > sha256sums)
printf 'Experimental artifacts: %s\n' "$out"
