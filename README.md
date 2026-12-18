# OpenWrt device recipes

Experimental device ports on pinned upstream OpenWrt, with hardware-specific acceleration and stock user applications. This is not an official OpenWrt build. The first target is the [Xiaomi AX3000T RD03v2](devices/rd03v2/README.md) (IPQ5018), **not** the MediaTek RD03 or RD23.

**Not ready to flash.** Applying patches does not establish that a build boots, preserves NAND data or accelerates traffic correctly. No automatic updates, flashing or public releases are enabled.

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

The [Actions workflow](.github/workflows/build.yml) configures relevant pull requests. A manual run builds experimental artifacts with seven-day retention. Check firmware redistribution rights before running builds on a public repository. No signing keys or publishing permissions are required.

## Maintenance

Keep upstream changes separate from board integration. When updating a pin, review the diff against the previous upstream base, retire merged fixes, recheck the final kernel operating points, and rerun device tests. Do not automatically import a reference project's new commits. Keep the OpenWrt configuration, package defaults and network policy intact except where required by the selected hardware data path.

The recipe is GPL-2.0-only. Imported files and patch contents retain their respective notices and terms. Firmware and board data are downloaded separately, not licensed by this repository.
