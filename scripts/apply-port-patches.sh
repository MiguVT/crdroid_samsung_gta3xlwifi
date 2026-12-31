#!/usr/bin/env bash
# Apply the LineageOS 24.0 (gta3xlwifi) platform port patches to a synced
# crDroid 17.0 tree. Run from the crDroid tree: scripts/apply-port-patches.sh "$PWD"
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOP="${1:-$PWD}"
PORT_DIR="${SCRIPT_DIR}/../patches/port"
CRDROID_DIR="${SCRIPT_DIR}/../patches/port-crdroid"

declare -A MAP=(
  [bionic]=bionic
  [build_make]=build/make
  [device_lineage_sepolicy]=device/lineage/sepolicy
  [external_boringssl]=external/boringssl
  [external_chromium-webview_patches]=external/chromium-webview/patches
  [external_e2fsprogs]=external/e2fsprogs
  [external_iptables]=external/iptables
  [frameworks_av]=frameworks/av
  [frameworks_base]=frameworks/base
  [frameworks_native]=frameworks/native
  [packages_apps_AudioFX]=packages/apps/AudioFX
  [packages_apps_Backgrounds]=packages/apps/Backgrounds
  [packages_modules_ConfigInfrastructure]=packages/modules/ConfigInfrastructure
  [packages_modules_Connectivity]=packages/modules/Connectivity
  [packages_modules_DnsResolver]=packages/modules/DnsResolver
  [packages_modules_NetworkStack]=packages/modules/NetworkStack
  [packages_modules_vndk]=packages/modules/vndk
  [packages_modules_Wifi]=packages/modules/Wifi
  [packages_screensavers_PhotoTable]=packages/screensavers/PhotoTable
  [system_core]=system/core
  [system_fs_fs_mgr]=system/fs/fs_mgr
  [system_memory_libmeminfo]=system/memory/libmeminfo
  [system_memory_lmkd]=system/memory/lmkd
  [system_netd]=system/netd
  [system_sepolicy]=system/sepolicy
  [system_vold]=system/vold
  [system_zygote]=system/zygote
)

for name in "${!MAP[@]}"; do
  project="${MAP[$name]}"
  dir="${TOP}/${project}"
  patch="${PORT_DIR}/${name}.patch"
  rebased="${CRDROID_DIR}/${name}.patch"

  if [ ! -e "${dir}/.git" ]; then
    echo "missing project: ${project}" >&2
    exit 1
  fi
  if git -C "${dir}" apply --reverse --check "${patch}" 2>/dev/null; then
    echo "already applied: ${project}"
    continue
  fi
  if git -C "${dir}" apply "${patch}" 2>/dev/null; then
    echo "applied: ${project}"
  elif [ -f "${rebased}" ] && git -C "${dir}" apply "${rebased}" 2>/dev/null; then
    echo "applied (crDroid rebase): ${project}"
  else
    echo "FAILED: ${project} (${patch})" >&2
    exit 1
  fi
done

# crDroid-only build/make fix: target files have no VENDOR/ directory for
# prebuilt vendor.img products, so PartitionBuildProps must skip it.
bm_fix="${CRDROID_DIR}/build_make_missing_partition_props.patch"
if [ -f "${bm_fix}" ] && [ -e "${TOP}/build/make/.git" ]; then
  if git -C "${TOP}/build/make" apply --reverse --check "${bm_fix}" 2>/dev/null; then
    echo "already applied: build/make missing-partition-props fix"
  elif git -C "${TOP}/build/make" apply "${bm_fix}" 2>/dev/null; then
    echo "applied: build/make missing-partition-props fix"
  else
    echo "FAILED: build/make missing-partition-props fix" >&2
    exit 1
  fi
fi

echo "done"
