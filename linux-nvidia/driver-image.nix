# SPDX-License-Identifier: Apache-2.0
{
  callPackage,
  dockerTools,
  driver,
  glibc,
  jq,
  kernel,
  lib,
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
  whenEnabled = category: lib.optionalString (lib.elem category categories);
  categoriesJson = lib.escapeShellArg (builtins.toJSON categories);
in
callPackage ../linux/image.nix {
  inherit kernel tag;
  fromImage = dockerTools.buildImage {
    name = "nvidia-guest";
    tag = driver.version;
    compressor = "none";
    extraCommands = ''
      set -o pipefail
      src="$TMPDIR/driver"
      PATH=${zstd.bin}/bin:$PATH sh ${driver.src} --extract-only --target "$src"

      ${whenEnabled "nvml" ''install -Dm755 -t usr/bin "$src/nvidia-smi"''}
      ${whenEnabled "nvpd" ''install -Dm755 -t usr/bin "$src/nvidia-persistenced"''}
      ${whenEnabled "opencl" ''install -Dm644 "$src/nvidia.icd" etc/OpenCL/vendors/nvidia.icd''}
      install -Dm644 "$src/LICENSE" usr/share/licenses/nvidia/LICENSE
      install -Dm644 -t lib/firmware/nvidia/${driver.version} "$src"/firmware/{gsp,ucodes}_*.bin

      ${jq.bin}/bin/jq -e --raw-output0 --argjson categories ${categoriesJson} '
        map(select(.type == "LIB" and (.is_32bit_compat | tostring) != "true")
          | select(any(.category[]; IN($categories[])))
          | .name) | unique[]
      ' "$src/sandboxutils-filelist.json" | while IFS= read -r -d "" lib; do
        case "$lib" in
          libcudadebugger.*|libnvidia-opticalflow.*|libvdpau_nvidia.*) continue ;;
        esac
        [[ $lib =~ ^lib[-a-zA-Z0-9_+]+\.so\.[0-9.]+$ ]] || exit 1
        install -Dm755 -t usr/lib/nvidia "$src/$lib"
        ln -s "$lib" "usr/lib/nvidia/''${lib%%.so.*}.so"
      done
      ${glibc.bin}/bin/ldconfig -n usr/lib/nvidia
      ${whenEnabled "cuda" "test -s usr/lib/nvidia/libcuda.so.1"}
    '';
  };
}
