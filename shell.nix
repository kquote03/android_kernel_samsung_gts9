{ pkgs ? import <nixpkgs> {} }:

let
  pythonCompat = pkgs.writeShellScriptBin "python" ''
    exec ${pkgs.python3}/bin/python3 "$@"
  '';
in
pkgs.mkShell {
  packages = with pkgs; [
    bash
    bc
    bison
    cpio
    dtc
    elfutils
    flex
    gawk
    gnugrep
    gnumake
    gnused
    lz4
    ncurses
    openssl
    pahole
    perl
    python3
    rsync
    unzip
    zip
    zstd
    pythonCompat
  ];

  shellHook = ''
    export BUILD_TARGET="gts9_eur_openx"
    export MODEL="$(echo "$BUILD_TARGET" | cut -d'_' -f1)"
    export PROJECT_NAME="$MODEL"
    export REGION="$(echo "$BUILD_TARGET" | cut -d'_' -f2)"
    export CARRIER="$(echo "$BUILD_TARGET" | cut -d'_' -f3)"
    export TARGET_BUILD_VARIANT="user"

    export CHIPSET_NAME="kalama"
    export ANDROID_BUILD_TOP="$PWD/Kernel"
    export TARGET_PRODUCT="gki"
    export TARGET_BOARD_PLATFORM="gki"

    export ANDROID_PRODUCT_OUT="$ANDROID_BUILD_TOP/out/target/product/$MODEL"
    export OUT_DIR="$ANDROID_BUILD_TOP/out/msm-$CHIPSET_NAME-$CHIPSET_NAME-$TARGET_PRODUCT"
    mkdir -p "$ANDROID_PRODUCT_OUT"

    export KBUILD_EXTRA_SYMBOLS="$ANDROID_BUILD_TOP/out/vendor/qcom/opensource/mmrm-driver/Module.symvers \
$ANDROID_BUILD_TOP/out/vendor/qcom/opensource/mm-drivers/hw_fence/Module.symvers \
$ANDROID_BUILD_TOP/out/vendor/qcom/opensource/mm-drivers/sync_fence/Module.symvers \
$ANDROID_BUILD_TOP/out/vendor/qcom/opensource/mm-drivers/msm_ext_display/Module.symvers \
$ANDROID_BUILD_TOP/out/vendor/qcom/opensource/securemsm-kernel/Module.symvers"

    export MODNAME="audio_dlkm"
    export KBUILD_EXT_MODULES="../vendor/qcom/opensource/mm-drivers/msm_ext_display \
../vendor/qcom/opensource/mm-drivers/sync_fence \
../vendor/qcom/opensource/mm-drivers/hw_fence \
../vendor/qcom/opensource/mmrm-driver \
../vendor/qcom/opensource/securemsm-kernel \
../vendor/qcom/opensource/display-drivers/msm \
../vendor/qcom/opensource/audio-kernel \
../vendor/qcom/opensource/camera-kernel"

    if [ -d "$ANDROID_BUILD_TOP/kernel_platform" ] && [ ! -f "$ANDROID_BUILD_TOP/.nix-shebang-patched" ]; then
      echo "Patching /bin/bash shebangs for NixOS compatibility..."
      while IFS= read -r -d '' file; do
        sed -i '1s|^#!/bin/bash$|#!/usr/bin/env bash|' "$file"
      done < <(find "$ANDROID_BUILD_TOP/kernel_platform" -type f -name '*.sh' -print0)
      touch "$ANDROID_BUILD_TOP/.nix-shebang-patched"
    fi

    echo "Samsung Tab S9 kernel shell ready."
    echo "Build with: cd Kernel && RECOMPILE_KERNEL=1 ./kernel_platform/build/android/prepare_vendor.sh sec \$TARGET_PRODUCT"
  '';
}
