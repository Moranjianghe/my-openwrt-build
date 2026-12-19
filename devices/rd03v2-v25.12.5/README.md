# RD03v2 — OpenWrt 25.12.5, AP-only NSS

This is a separate recipe for the Qualcomm Xiaomi AX3000T RD03v2 (IPQ5018 + QCN6122, AN8855, 256 MiB), not the MediaTek variant. It preserves the existing repository recipe and CI defaults. It includes wired NSS/ECM and PPPoE, dual-band ath11k wifili offload, LuCI and NSS 12.5 LOW. Mesh, regulatory overrides, and extra NFC/watchdog services are not enabled. Do not override the platform upgrade guards.

## Build

On a Linux host with OpenWrt build prerequisites, run from the repository root:

```sh
bash scripts/build-rd03v2-v25.12.5.sh configure
JOBS=8 bash scripts/build-rd03v2-v25.12.5.sh build
```

Each run creates an independent workspace under `work/`. Configure mode applies the source patches, verifies both board files and resolves Kconfig. Build mode also produces the firmware. `sources.lock` pins OpenWrt, packages, LuCI, NSS and the ADCDS board-data source; `openwrt.patch` and `nss.patch` capture the tested adaptations, including the AP-only rebase of the qosmio wireless donor `92a2d104145c8d265851c4b388a41bd8e9c21cd9`. The board data is fetched by revision and SHA-256 checked, not dumped from the router. No account credentials, SSH keys, personal SSIDs or settings backups are part of the recipe.

## Hardware validation and scope

The original tested sysupgrade image had SHA-256 `ef5d65b2299bdb3b086215054105fb5d3d6881604977d1ceb5251ebf956b61ab`. This identifies the tested artifact, not a promise that other build environments produce byte-identical images. A fresh recipe configure run matched the tested `.config` byte for byte, and the qualcommax and mac80211 source trees matched.

On hardware: booted from NAND; wired management, LuCI and PPPoE worked; IPv4 ECM reported active accelerated connections. Each band was tested individually; the corresponding wifili PDEV RX/TX counters rose (+52,935/+67,990 for 2.4 GHz, +261,797/+422,790 for 5 GHz). The lowest observed MemAvailable in those separate runs was 41,548 KiB. Dual-band concurrent PPPoE stress, extended soak, and 160 MHz were not validated.

For a fresh installation, set the root password, configure WAN and WPA privately, set the actual local country code, and use separate SSIDs during validation. Leave firewall flow offload disabled; verify packet steering is off explicitly if benchmarking NSS. Keep the known-good wired image and backup separately. Do not treat this recipe’s generated initramfs artifacts as a replacement for a previously verified rescue jumpboard.
