{ pkgs ? import <nixpkgs> {} }:

let
  llvm = pkgs.llvmPackages_18;
  pythonCompat = pkgs.writeShellScriptBin "python" ''
    exec ${pkgs.python3}/bin/python3 "$@"
  '';
in
pkgs.mkShell {
  packages = with pkgs; [
    coreutils
    bash
    bc
    bison
    llvm.clang-unwrapped
    cpio
    dtc
    elfutils
    flex
    gawk
    gnugrep
    gnumake
    gnused
    findutils
    gnutar
    kmod
    libabigail
    llvm.bintools
    lz4
    m4
    ncurses
    openssl
    pahole
    perl
    python3
    pkg-config
    rsync
    util-linux
    unzip
    zip
    zlib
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
    export ALLOW_MISSING_NDK="1"
    export HERMETIC_TOOLCHAIN="0"
    export SKIP_ABI_DUMP="1"
    export BUILD_GKI_CERTIFICATION_TOOLS="0"
    export SKIP_GKI_CERTIFICATION_TOOLS="1"
    export SKIP_SYSTEM_DLKM_IMAGE="1"
    export SKIP_VENDOR_DLKM_IMAGE="1"
    export LLVM=1
    export LLVM_IAS=1
    export CC="${llvm.clang-unwrapped}/bin/clang"
    export HOSTCC="cc"
    export HOSTCXX="c++"
    export LD="${llvm.bintools}/bin/ld.lld"
    export CLANG_TRIPLE="aarch64-linux-gnu-"
    export NIX_HARDENING_ENABLE=""
    export CPATH="${pkgs.zlib.dev}/include''${CPATH:+:$CPATH}"
    export LIBRARY_PATH="${pkgs.glibc.out}/lib:${pkgs.zlib.out}/lib''${LIBRARY_PATH:+:$LIBRARY_PATH}"
    export PKG_CONFIG_PATH="${pkgs.zlib.dev}/lib/pkgconfig''${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
    export PATH="$PWD/tools:$PATH"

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
      echo "Patching shebangs for NixOS compatibility..."
      while IFS= read -r -d $'\0' file; do
        sed -i '1s|^#!/bin/bash$|#!/usr/bin/env bash|' "$file"
        sed -i '1s|^#!/bin/sh$|#!/usr/bin/env sh|' "$file"
      done < <(find "$ANDROID_BUILD_TOP/kernel_platform" -type f -name '*.sh' -print0)
      touch "$ANDROID_BUILD_TOP/.nix-shebang-patched"
    fi

    if [ -d "$ANDROID_BUILD_TOP/kernel_platform" ]; then
      clang_ver="r450784e"
      clang_dir="$ANDROID_BUILD_TOP/kernel_platform/prebuilts/clang/host/linux-x86/clang-$clang_ver/bin"
      buildtools_dir="$ANDROID_BUILD_TOP/kernel_platform/prebuilts/build-tools/linux-x86/bin"
      buildtools_path_dir="$ANDROID_BUILD_TOP/kernel_platform/build/kernel/build-tools/path/linux-x86"
      mkdir -p "$clang_dir" "$buildtools_dir" "$buildtools_path_dir"

      ln -sf "${llvm.clang-unwrapped}/bin/clang" "$clang_dir/clang"
      ln -sf "${llvm.clang-unwrapped}/bin/clang++" "$clang_dir/clang++"
      ln -sf "${llvm.bintools}/bin/ld.lld" "$clang_dir/ld.lld"
      ln -sf "${llvm.bintools}/bin/llvm-ar" "$clang_dir/llvm-ar"
      ln -sf "${llvm.bintools}/bin/llvm-nm" "$clang_dir/llvm-nm"
      ln -sf "${llvm.bintools}/bin/llvm-objcopy" "$clang_dir/llvm-objcopy"
      ln -sf "${llvm.bintools}/bin/llvm-objdump" "$clang_dir/llvm-objdump"
      ln -sf "${llvm.bintools}/bin/llvm-readelf" "$clang_dir/llvm-readelf"
      ln -sf "${llvm.bintools}/bin/llvm-size" "$clang_dir/llvm-size"
      ln -sf "${llvm.bintools}/bin/llvm-strip" "$clang_dir/llvm-strip"

      for tool in flex m4 sed tr awk grep find xargs readlink nproc dirname basename expr sort uniq cut; do
        tool_path="$(command -v "$tool" || true)"
        if [ -n "$tool_path" ]; then
          ln -sf "$tool_path" "$buildtools_dir/$tool"
        fi
      done

      dtc_path="$(command -v dtc || true)"
      if [ -n "$dtc_path" ]; then
        ln -sf "$dtc_path" "$buildtools_path_dir/dtc"
      fi

      bison_real="$(command -v bison || true)"
      if [ -n "$bison_real" ]; then
        bison_datadir="$($bison_real --print-datadir 2>/dev/null || true)"
        rm -f "$buildtools_dir/bison"
        cat > "$buildtools_dir/bison" <<EOF
#!/usr/bin/env bash
export BISON_PKGDATADIR="$bison_datadir"
exec "$bison_real" "\$@"
EOF
        chmod +x "$buildtools_dir/bison"
      fi
    fi

    echo "Samsung Tab S9 kernel shell ready."
    echo "Build with: cd Kernel && RECOMPILE_KERNEL=1 ./kernel_platform/build/android/prepare_vendor.sh sec"
  '';
}
