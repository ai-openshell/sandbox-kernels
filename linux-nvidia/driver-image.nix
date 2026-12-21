# SPDX-License-Identifier: Apache-2.0
{
  callPackage,
  driver,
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
  toolkit = callPackage ./toolkit.nix { };
  whenEnabled = category: lib.optionalString (lib.elem category categories);
  categoriesJson = lib.escapeShellArg (builtins.toJSON categories);
  root =
    runCommand "nvidia-guest-${driver.version}"
      {
        nativeBuildInputs = [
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

        ${whenEnabled "nvml" ''install -Dm755 -t usr/bin "$src/nvidia-smi"''}
        ${whenEnabled "nvpd" ''
          install -Dm755 -t usr/bin "$src/nvidia-persistenced"
          # NVRC bind-mounts the daemon's runtime directory on the read-only disk.
          install -d run/nvidia-persistenced
        ''}
        ${whenEnabled "opencl" ''install -Dm644 "$src/nvidia.icd" etc/OpenCL/vendors/nvidia.icd''}
        install -Dm644 "$src/LICENSE" usr/share/licenses/nvidia/LICENSE
        install -Dm644 -t lib/firmware/nvidia/${driver.version} "$src"/firmware/{gsp,ucodes}_*.bin
        cp -rL ${kernel.modulesTree}/lib/modules lib/

        # NVRC resolves the toolkit under /bin and driver libraries by multiarch tuple.
        cp -r ${toolkit}/. usr/
        ln -s usr/bin bin
        libdir=usr/lib/${cpu}-linux-gnu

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
