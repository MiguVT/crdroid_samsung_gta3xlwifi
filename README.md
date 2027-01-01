# crDroid 13.2 for Samsung Galaxy Tab A 10.1 (2019) SM-T510 / gta3xlwifi

Build setup for **crDroid 13.2 (Android 17 / LineageOS 24.0)** on the Samsung
Galaxy Tab A 10.1 (2019) Wi-Fi (`gta3xlwifi`, Exynos 7904).

Maintained by [@miguvt](https://github.com/MiguVT).

> **Status:** tested on the SM-T510 and working, but this project will not
> receive big changes. I am preparing this tablet as a gift for a friend of a
> friend who does not have any tablet.

The device bring-up comes from [oddhap](https://github.com/oddhap/android_build_samsung_gta3xlwifi),
which maintains the LineageOS 24.0 (Android 17) port for this tablet (native
ARM64 userspace with retained ARM32 Samsung HAL/TEE services).

## What is here

- `local_manifests/gta3xlwifi.xml`: crDroid `17.0` overlay with
  - `device/samsung/gta3xlwifi` (`oddhap/android_device_samsung_gta3xlwifi`,
    `lineage-24.0-arm64`)
  - `vendor/samsung/gta3xlwifi` (`oddhap/android_vendor_samsung_gta3xlwifi`,
    `lineage-24.0`)
  - `prebuilts/vndk/v30`: AOSP `android-14.0.0_r75` VNDK 30 runtime for the
    Android 11 Samsung vendor HALs/TEE
  - `build/make` replaced with `MiguVT/android_build` (`17.0-pong`) and
    `hardware/lineage/compat` with `MiguVT/android_hardware_lineage_compat`
    (`lineage-24.0-pong`), same generic fixes as the Nothing Phone (2) and
    Pixel 8a trees
- `patches/port/`: the 28 platform patches of the LineageOS 24.0 port
  (source-lock `port-20261228-71`), applied on top of crDroid 17.0. The device
  tree patch is not applied (`device/samsung/gta3xlwifi` already contains it).
  - `patches/port-crdroid/`: rebased patches for crDroid forks
    (`device/lineage/sepolicy`, `system/memory/libmeminfo`), plus a small
    `build/make` fix (`build_make_missing_partition_props.patch`) so the
    releasetools skip partitions without a directory in target-files (the
    prebuilt vendor image leaves no `VENDOR/` tree). Without it
    `make_recovery_patch` dies with `KeyError: 'vendor'`.
- `scripts/`: `build.sh`, `sign-release.sh`, `apply-port-patches.sh`,
  `run-lowmem.sh` (Go heap caps for the Soong analyzer on a 62 GB host),
  `android-shell.nix` for NixOS.

The device tree and kernel are the prebuilt ones from the LineageOS 24.0
build 71 (`lineage-24.0-20261228-UNOFFICIAL-gta3xlwifi.zip`):

- `device/samsung/gta3xlwifi/prebuilt/Image` (kernel, sha256
  `9a1429734856fa94392aee42186039f41d2223272bc4d05d285256d5d8298382`)
- `device/samsung/gta3xlwifi/prebuilt/dtbo.img` (sha256
  `b9041c37713a745290d9a0203423436b6caa7a1307ced79b6963b4f1f0271c4b`)
- `device/samsung/gta3xlwifi/prebuilt/vendor.img` (sparse, sha256
  `c309327c92a38ae57addbe690d03cd1ebe8a32d8cfb9fe7de5749f38a2dded34`)
- `device/samsung/gta3xlwifi/configs/stock/` and `prebuilt/` are not tracked
  by the device repository; copy them from the release inputs listed above
  before building.

## Build

```bash
# Sync crDroid 17.0
repo init -u https://github.com/crdroidandroid/android.git -b 17.0 --git-lfs --no-clone-bundle
mkdir -p .repo/local_manifests
cp local_manifests/gta3xlwifi.xml .repo/local_manifests/gta3xlwifi.xml
repo sync -c --no-tags --no-clone-bundle -j8

# Apply the port patches (26 apply cleanly, 2 are the rebased versions)
scripts/apply-port-patches.sh "$PWD"

# Build (lineage_gta3xlwifi, cp2a, userdebug)
ROM_DIR=$PWD scripts/build.sh
```

Output: `out/target/product/gta3xlwifi/crDroidAndroid-17.0-<date>-gta3xlwifi-v13.2.zip`
(unsigned). The build output can live on another disk through an `out`
symlink.

## Sign

The host signing tools are not built by `target-files-package`; build them
once:

```bash
ROM_DIR=$PWD JOBS=16 BUILD_AFFINITY=0 BUILD_NICE=5 \
  TARGET="sign_target_files_apks ota_from_target_files" scripts/build.sh
```

Then:

```bash
ROM_DIR=$PWD KEYS_DIR=/mnt/data/OwnCloud/Backups/Keys scripts/sign-release.sh
```

Output: `out/target/product/gta3xlwifi/crDroidAndroid-17.0-<date>-gta3xlwifi-v13.2-signed.zip`
plus `.sha256sum`. Note: run `sign-release.sh` without a redirect to a pipe
or from an environment where `.tools/fhs` can start a fresh bubblewrap; if
`sign_target_files_apks` is not on `PATH` the script re-enters the FHS wrapper
and nested bubblewrap fails with `ENOSPC`.

## Built

- `crDroidAndroid-17.0-20261231-gta3xlwifi-v13.2-signed.zip` (2026-12-31)
  - crDroid 13.2, Android 17, security patch 2026-12-01, userdebug, signed
    with the shared Nothing Phone (2) / Pixel 8a release keys.
  - SHA-256: `a5649c25218c2b1ff547d1dc98f7bfb951f39a724ce01a4ca9d77864b758843a`
  - Layout: non-A/B block OTA (`system.new.dat.br`, `vendor.new.dat.br`,
    `boot.img`), boot header `17.0.0 / 2026-11-01`, recovery untouched
    (guards from the device `releasetools.py`).
  - https://github.com/MiguVT/crdroid_samsung_gta3xlwifi/releases/tag/crdroid-13.2-20261231
- OrangeFox R12.0 (build only, does not boot on the SM-T510):
  https://github.com/MiguVT/ofox_samsung_gta3xlwifi/releases/tag/R12.0-gta3xlwifi-20261231

## Install

The tablet is non-A/B with a separate recovery partition. The ROM is signed
with the shared Nothing Phone (2) / Pixel 8a release keys.

- Recovery: the ARM64 TWRP 3.7.1_12 from
  [oddhap/android_device_samsung_gta3xlwifi_twrp](https://github.com/oddhap/android_device_samsung_gta3xlwifi_twrp)
  with the header OS/SPL word patched to `0x220001ab` (matches the Android 17
  boot image and the OTA recovery preflight). OrangeFox `fox_16.0` does not
  boot on this kernel.
- Flash the crDroid OTA from recovery (sideload or install). A clean flash
  (format data) is required when coming from a ROM signed with other keys.

## Credits

- [crDroid Android](https://github.com/crdroidandroid), [LineageOS](https://lineageos.org)
- [oddhap/android_build_samsung_gta3xlwifi](https://github.com/oddhap/android_build_samsung_gta3xlwifi):
  LineageOS 24.0 device port, patches, kernel and vendor inputs
- [MiguVT/ofox_samsung_gta3xlwifi](https://github.com/MiguVT/ofox_samsung_gta3xlwifi)
  OrangeFox recovery build
