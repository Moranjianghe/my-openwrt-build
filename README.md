# OpenWrt device recipes

Experimental device ports on pinned upstream OpenWrt, with hardware-specific acceleration and stock user applications. This is not an official OpenWrt build. The first target is the [Xiaomi AX3000T RD03v2](devices/rd03v2/README.md) (IPQ5018), **not** the MediaTek RD03 or RD23.

**Not ready to flash.** Applying patches does not establish that a build boots, preserves NAND data or accelerates traffic correctly. Builds are produced and published automatically, but every image is experimental: do not flash without recovery access and verified backups.

## Hardware-tested 25.12.5 recipe

The [separate RD03v2 25.12.5 recipe](devices/rd03v2-v25.12.5/README.md) records the AP-only dual-band wifili, wired NSS and LuCI build tested on hardware. See its validation scope and build command. The default recipe and automated builds below are unchanged.

## Full ADCDS v1.14 NSS profile (experimental)

For the full [ADCDS v1.14](https://github.com/ADCDS/openwrt-xiaomi-ax3000t-rd03v2/tree/v1.14) feature set, use the separate [build entry point](scripts/build-rd03v2-adcds.sh). It runs the pinned upstream build scripts with NSS, the pinned qosmio Wi-Fi donor and `KMODS=1` on OpenWrt snapshot `25ee126`, **not 25.12.5**. It does not change the nightly or AP-only recipes. Use the prerequisites below plus Python 3. To prepare and check the configuration without compiling:

```bash
bash scripts/build-rd03v2-adcds.sh configure
```

The script looks for pinned commits in existing `work/port-25.12/` checkouts first, then in `work/adcds-cache/`. Only missing revisions require a GitHub fetch (up to three attempts using your Git/proxy settings). Each run checks out clean copies before applying overlays. Build mode also seeds `dl/` from `work/port-25.12/wifi-ap-25.12.5/dl/` when present. Missing source archives still require network access.

To build in a fresh workspace (allow several hours):

```bash
JOBS=4 bash scripts/build-rd03v2-adcds.sh build
```

This profile includes 802.11s NSS mesh, full wpad, country selection, ADCDS's UK regulatory fix, LuCI, NFC, the radio watchdog and NSS buffer management. **The upstream NFC service clears the tag by default on boot**; Wi-Fi credential sharing is opt-in. No private profile is imported. Optional kernel modules and AmneziaWG are packaged separately, not installed by default. Check the reported package errors and use modules only from the matching build.

The standard RAM installer has Wi-Fi off. The optional beaconing installer and release archive are separate upstream packaging steps, not run here. Follow the [v1.14 installation and recovery instructions](https://github.com/ADCDS/openwrt-xiaomi-ax3000t-rd03v2/blob/v1.14/docs/installation-and-usage.md); do not assume in-place upgrades from another recipe are safe.

## Build

Use an unprivileged Linux account, a case-sensitive filesystem, Git, curl and the [OpenWrt build prerequisites](https://openwrt.org/docs/guide-developer/toolchain/install-buildsystem). Use a checkout path without spaces. Each invocation creates a separate workspace under `work/`. The source commits and board data are pinned; the host toolchain is not, and byte-for-byte reproducibility has not been tested.

To resolve dependencies and check the generated configuration only:

```bash
scripts/build.sh configure
```

To build from scratch and check the image manifest:

```bash
JOBS=4 scripts/build.sh build
```

The script prints the output directory. Keep the checksums, source lock, patch hashes, final configuration and manifest with the images. The checksums detect corruption; they are not signatures. The upstream snapshot repositories move independently, so do not assume binary kernel module compatibility.

The [build workflow](.github/workflows/build.yml) configures relevant pull requests, and a manual run produces a seven-day artifact. Scheduled and tagged builds are described under [Automation](#automation). Check firmware redistribution rights before publishing builds from a public repository; release assets are public.

## Automation

The workflows run in the public repository with the default `GITHUB_TOKEN`. No signing keys or publishing secrets are stored.

| Workflow | Trigger | Result |
| --- | --- | --- |
| [build](.github/workflows/build.yml) | pull request, manual dispatch | configuration check, or a seven-day artifact |
| [nightly](.github/workflows/nightly.yml) | 02:00 Asia/Shanghai, after a day with pushes to `main` | rolling `nightly` prerelease and artifact |
| [release](.github/workflows/release.yml) | push of a `v*` tag | release with the image, manifest and checksums |
| [adcds](.github/workflows/adcds.yml) | manual dispatch | seven-day artifact of the full ADCDS profile, optional `adcds-*` prerelease |
| [upstream](.github/workflows/upstream.yml) | daily | issue when `openwrt-25.12` gains a newer `v25.12.x` tag |

The nightly run checks GitHub's push events for `main` in the preceding 24 hours. Events can be delayed; use manual dispatch on `main` if the scheduled build misses a push. The workflow replaces the assets of the `nightly` prerelease instead of creating a tag per build, so one download URL stays valid. Both releases and artifacts include `patches.sha256` and `sha256sums`.

The `adcds` workflow builds the full ADCDS v1.14 profile (NSS and NSS Wi-Fi, `KMODS=1`) from the same pinned sources as [the ADCDS build entry point](scripts/build-rd03v2-adcds.sh). It does not replace the default recipe used by `build`, `nightly` or `release`. Its optional prerelease requires an `adcds-` tag, so the `v*` release workflow is not triggered. The asset set omits the beaconing `-wifi` initramfs pair produced by ADCDS's own release tooling, and the cloud-built images are experimental.

The `upstream` workflow only reports new stable tags. It never rewrites `sources.lock`: the patch series is tied to one OpenWrt base, and the pinned snapshot and `openwrt-25.12` do not share a kernel series (Linux 6.18 against 6.12). Bumping a pin is a manual rebase followed by `scripts/build.sh configure` and `scripts/build.sh build`.

GitHub may disable scheduled workflows in a public repository after 60 days without activity. Re-enable them from the Actions tab if needed.

## Updating a router

GitHub Actions automates building and downloading images, not installing them. The RD03v2 upgrade hook in [100-rd03v2.patch](devices/rd03v2/patches/100-rd03v2.patch) accepts upgrades only from initramfs. It rejects an in-place upgrade from the installed system. Do not bypass that check or assume settings will survive; verify recovery and back up the router independently before testing an upgrade.

## Maintenance

Keep upstream changes separate from board integration. When updating a pin, review the diff against the previous upstream base, retire merged fixes, recheck the final kernel operating points, and rerun device tests. Do not automatically import a reference project's new commits. Keep the OpenWrt configuration, package defaults and network policy intact except where required by the selected hardware data path.

The recipe is GPL-2.0-only. Imported files and patch contents retain their respective notices and terms. Firmware and board data are downloaded separately, not licensed by this repository.
