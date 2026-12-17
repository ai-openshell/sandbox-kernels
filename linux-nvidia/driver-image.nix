# SPDX-License-Identifier: Apache-2.0
{
  binutils,
  callPackage,
  driver,
  fetchurl,
  glibc,
  jq,
  kernel,
  lib,
  runCommand,
  stdenv,
  zstd,
  tag ? "${kernel.version}-nvidia-${driver.version}",
  categories ? [
    "cuda"
    "opencl"
    "nvml"
    "nvpd"
    "video"
    "nvsandboxutils"
  ],
}:
let
  cpu = stdenv.hostPlatform.parsed.cpu.name;
  arch = if stdenv.hostPlatform.isAarch64 then "arm64" else "amd64";
  toolkit = fetchurl {
    url = "https://nvidia.github.io/libnvidia-container/stable/deb/${arch}/nvidia-container-toolkit-base_1.20.3-1_${arch}.deb";
    sha256 =
      {
        amd64 = "4c71bb7336a2730a039ee87ed70e518fa004474b73fceaa8be95d04c9920b79c";
        arm64 = "537aff8d4197fbc81676697711196b6caacfe7463f111a2f87dd18caf9eae762";
      }
      .${arch};
  };
  whenEnabled = category: lib.optionalString (lib.elem category categories);
  categoriesJson = lib.escapeShellArg (builtins.toJSON categories);
  root =
    runCommand "nvidia-guest-${driver.version}"
      {
        nativeBuildInputs = [
          binutils
          jq
          zstd
        ];
        allowedReferences = [ ];
      }
      ''
        set -o pipefail
        src="$TMPDIR/driver"
        sh ${driver.src} --extract-only --target "$src"
        mkdir "$out"
        cd "$out"

        # NVRC resolves the toolkit under /bin and driver libraries by multiarch tuple.
        ar p ${toolkit} data.tar.xz | tar -xJ ./usr/bin/nvidia-{ctk,cdi-hook} \
          ./usr/share/doc/nvidia-container-toolkit-base/copyright
        ln -s usr/bin bin
        libdir=usr/lib/${cpu}-linux-gnu

        ${whenEnabled "nvml" ''install -Dm755 -t usr/bin "$src/nvidia-smi"''}
        ${whenEnabled "nvpd" ''install -Dm755 -t usr/bin "$src/nvidia-persistenced"''}
        ${whenEnabled "opencl" ''install -Dm644 "$src/nvidia.icd" etc/OpenCL/vendors/nvidia.icd''}
        install -Dm644 "$src/LICENSE" usr/share/licenses/nvidia/LICENSE
        install -Dm644 -t lib/firmware/nvidia/${driver.version} "$src"/firmware/{gsp,ucodes}_*.bin
        cp -rL ${kernel.modulesTree}/lib/modules lib/

        jq -e --raw-output0 --argjson categories ${categoriesJson} '
          map(select(.type == "LIB" and (.is_32bit_compat | tostring) != "true")
            | select(any(.category[]; IN($categories[])))
            | .name) | unique[]
        ' "$src/sandboxutils-filelist.json" | while IFS= read -r -d "" lib; do
          case "$lib" in
            libcudadebugger.*|libnvidia-opticalflow.*|libvdpau_nvidia.*) continue ;;
          esac
          [[ $lib =~ ^lib[-a-zA-Z0-9_+]+\.so\.[0-9.]+$ ]] || exit 1
          install -Dm755 -t "$libdir" "$src/$lib"
          ln -s "$lib" "$libdir/''${lib%%.so.*}.so"
        done
        ${glibc.bin}/bin/ldconfig -n "$libdir"
        ${whenEnabled "cuda" ''test -s "$libdir/libcuda.so.1"''}
      '';
in
callPackage ../linux/image.nix {
  inherit kernel tag;
  extraFiles = [ (callPackage ./gpu-disk.nix { inherit root; }) ];
}
