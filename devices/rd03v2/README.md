# Xiaomi Mi Router AX3000T v2 (RD03v2)

**Experimental, unverified on hardware. Do not flash.** Qualcomm IPQ5018, QCN6122, AN8855, 256 MiB RAM and 128 MiB SPI NAND. The MediaTek RD03 and RD23 are incompatible. No installer, conversion from another layout or recovery procedure is supplied.

## Source boundaries

The base is [upstream OpenWrt](https://github.com/openwrt/openwrt/commit/76d6b7fdbf0bc84bc4c89158faed8fe33beaf1e3), Linux 6.18.55. The OpenWrt checkout never switches to a fork. See [sources.lock](sources.lock) for the exact inputs. The NSS feed is a build input, not an additional runtime APK repository.

The driver changes are adapted from [Stanislaw Pal's IPQ50xx tree](https://github.com/kuncy7/openwrt-nss-edma), [snapshot c36db6321c archived by ADCDS](https://github.com/ADCDS/openwrt/tree/c36db6321c11595dc45a160cdab36b5c2d787744). The [NSS packages](https://github.com/kuncy7/nss-packages) are likewise fetched at a fixed revision from the ADCDS mirror. Additional fixes come from [Adriel Santos's RD03v2 port at 403006023f](https://github.com/ADCDS/openwrt-xiaomi-ax3000t-rd03v2/tree/403006023f51c9088f32ec5e12d34fcb94facc87). Track [upstream review](https://github.com/openwrt/openwrt/pull/25546) for replacements. Neither project's build scripts or release images are used.

| Patch | Purpose |
| --- | --- |
| 010 | Linux DSA taggers, AN8855, IPQ5018 DWMAC/NSS interfaces, ECM hooks, NAND and WCSS. Restore upstream CPU operating points by excluding 0973–0975. Exclude bring-up debug settings. |
| 020 | mac80211, ath11k NSS, 256 MiB buffers and late PHY discovery. Fix non-mesh context; NSS mesh is not selected. |
| 030 | DWMAC and DSA glue, NSS startup and network integration. Excludes the NSS LuCI app, QoS service, other switch helper modules and a quad-core sysctl preset. |
| 040 | Selected ADCDS receive, transmit, radio recovery, SMP2P and VLAN fixes. No regulatory overrides. |
| 100 | RD03v2 DTS, board data, firmware names, ART calibration, three LAN ports and WAN, stock boot confirmation and image support. Let NAND geometry determine ECC as in ADCDS patch 0014. |

The `nss/` overlay carries ADCDS fixes for ECM QoS tags and disables untested offloads. The `boards` entry fetches just two board data files; [boards.sha256](boards.sha256) pins their contents. No NFC service, custom watchdog, first-boot wireless setup, additional VPN software, package signing keys or third-party package servers are imported.

### Base drift

The patch series rewrites Linux 6.18 files from `main`. It does not apply unmodified to `openwrt-25.12`, which ships Linux 6.12, so following the stable release branch needs a rebase of the whole series first. The [upstream workflow](../../.github/workflows/upstream.yml) reports new `v25.12.x` tags but never changes [sources.lock](sources.lock).

## Validation gates

- Confirm the resolved configuration and image manifest using the [build instructions](../../README.md). Inspect boot logs, stock partition boundaries, NAND model and ECC, calibration data, unique MAC addresses, LEDs, buttons and all four physical ports on the actual unit.
- The design uses the stock Xiaomi split kernel/rootfs UBI layout. The upgrade hook refuses in-place upgrades outside initramfs. This is not proof that an initial write is safe. Never force an image past validation. Establish independent recovery and verified backups before any write.
- Check both radios concurrently under sustained traffic and low memory. Verify NSS counters and compare CPU load and throughput with host forwarding. The reference offload path disables kernel flow offloading and packet steering to avoid competing forwarding paths. Check firewall isolation, VLANs, IPv6, PPPoE and software fallback explicitly.
- Verify cold boots, recovery and upgrades before considering a release. Review the redistribution terms for each firmware blob and provide corresponding source for distributed GPL binaries.
