#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
recipe=$(realpath "$(dirname "$0")/../devices/rd03v2")
work=$(realpath "${1:?expected a fresh source workspace}")
tree=$work/openwrt
(cd "$work/boards" && sha256sum -c "$recipe/boards.sha256")
for patch in "$recipe"/patches/*.patch; do
    git -C "$tree" apply --whitespace=nowarn "$patch"
done
install -Dm644 -t "$tree/package/firmware/ipq-wifi/files" "$work"/boards/board-xiaomi_mi-router-ax3000t-v2.{ipq5018,qcn6122}
for file in "$recipe"/nss/*/patches/*.patch; do
    target=$work/nss/${file#"$recipe/nss/"}
    test ! -e "$target"
    install -Dm644 "$file" "$target"
done
git -C "$work/nss" apply "$recipe/nss/ipq50xx-clients.patch"
for feed in packages luci nss; do
    printf 'src-link %s %s\n' "$feed" "$work/$feed"
done > "$tree/feeds.conf"
cd "$tree"
./scripts/feeds update -a
./scripts/feeds install luci nss-firmware qca-nss-drv qca-nss-clients qca-nss-ecm
cp "$recipe/config.diff" .config
make defconfig
"$recipe/../../scripts/check.sh" "$tree"
