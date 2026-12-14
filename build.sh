#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$repo_root"

if ! command -v west >/dev/null 2>&1; then
    echo "west is not installed or not on PATH." >&2
    exit 1
fi

if ! west topdir >/dev/null 2>&1; then
    echo "No west workspace found. Initialize it with 'west init -l config', then run 'west update'." >&2
    exit 1
fi

pdf_module="$repo_root/zmk-persistent-default-layer"
if [[ ! -f "$pdf_module/zephyr/module.yml" ]]; then
    echo "Missing PDF behavior module at $pdf_module." >&2
    echo "The keymap uses this module, but its west.yml entry is disabled; provide the module checkout before building." >&2
    exit 1
fi

zephyr_modules=()
while IFS=' ' read -r project_name project_path; do
    # This project is the remote copy of this checkout and has stale board files.
    [[ "$project_name" == "zmk-sofle" ]] && continue

    module_root="$repo_root/$project_path"
    if [[ -f "$module_root/zephyr/module.yml" || -f "$module_root/zephyr/CMakeLists.txt" ]]; then
        zephyr_modules+=("$module_root")
    fi
done < <(west list -f '{name} {path}')

if ((${#zephyr_modules[@]} == 0)); then
    echo "No Zephyr modules found in the west workspace. Run 'west update' and try again." >&2
    exit 1
fi

printf -v zephyr_module_list '%s;' "${zephyr_modules[@]}"
zephyr_module_list="${zephyr_module_list%;}"

echo "Building Sofle_v2 - Right"
west build -p always -d build/sofle_v2_right -s zmk/app -b sofle_v2_right -- \
    "-DBOARD_ROOT=$repo_root" \
    "-DZEPHYR_MODULES=$zephyr_module_list" \
    "-DZMK_EXTRA_MODULES=$pdf_module" \
    "-DZMK_CONFIG=$repo_root/config" \
    -DSHIELD=nice_view

echo "Building Sofle_v2 - Left"
west build -p always -d build/sofle_v2_left -s zmk/app -b sofle_v2_left -- \
    "-DBOARD_ROOT=$repo_root" \
    "-DZEPHYR_MODULES=$zephyr_module_list" \
    "-DZMK_EXTRA_MODULES=$pdf_module" \
    "-DZMK_CONFIG=$repo_root/config" \
    -DSHIELD=nice_view \
    '-DSNIPPET=studio-rpc-usb-uart;zmk-usb-logging' \
    -DCONFIG_ZMK_STUDIO=y \
    -DCONFIG_ZMK_STUDIO_LOCKING=n
