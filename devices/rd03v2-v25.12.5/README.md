# RD03v2 — OpenWrt 25.12.5, AP-only NSS

This is a separate recipe for the Qualcomm Xiaomi AX3000T RD03v2 (IPQ5018 + QCN6122, AN8855, 256 MiB), not the MediaTek variant. It preserves the existing repository recipe and CI defaults. It includes wired NSS/ECM and PPPoE, dual-band ath11k wifili offload, LuCI and NSS 12.5 LOW. Mesh, regulatory overrides, and extra NFC/watchdog services are not enabled. Do not override the platform upgrade guards.

## Configuration provenance and country selection

The [ADCDS RD03v2 releases](https://github.com/ADCDS/openwrt-xiaomi-ax3000t-rd03v2/releases) were a reference for this port. [v1.14](https://github.com/ADCDS/openwrt-xiaomi-ax3000t-rd03v2/tree/47cb604e5ec938d359d47e7e2132b8897a5d1a68) supplied the board data pinned in `sources.lock`. Other settings may have been informed by that project, but this is not a copy of its release configuration.

`ATH_USER_REGD` is a local difference. ADCDS v1.14's [ath.mk](https://github.com/ADCDS/openwrt-xiaomi-ax3000t-rd03v2/blob/v1.14/files/package/kernel/mac80211/ath.mk#L87-L89) defaults it to `y`, and neither its [build script](https://github.com/ADCDS/openwrt-xiaomi-ax3000t-rd03v2/blob/v1.14/build.sh) nor its NSS config fragment disables it. Its [GB investigation](https://github.com/ADCDS/openwrt-xiaomi-ax3000t-rd03v2/blob/v1.14/docs/regulatory-gb-5ghz.md) describes forwarding country requests to the firmware. Earlier local NSS configurations also had it enabled. Commit `493cf3d` preserved the tested AP-only configuration with the option disabled in [config.diff](config.diff#L5) and enforced that choice in the [build script](../../scripts/build-rd03v2-v25.12.5.sh#L40). The original reason for disabling it is undocumented; there is no evidence that NSS requires it.

In the tested build, `CPTCFG_ATH_REG_DYNAMIC_USER_REG_HINTS` was also unset. The ath11k notifier in backports 6.18.26 (`drivers/net/wireless/ath/ath11k/reg.c`) returns before forwarding user country requests. Check each self-managed PHY with `iw reg get`, not just the global entry. On the tested router both PHYs reported US while UCI and the global domain showed NZ. This does not establish a firmware or board-data lock.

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
