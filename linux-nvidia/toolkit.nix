# SPDX-License-Identifier: Apache-2.0
{
  fetchurl,
  stdenv,
}:
let
  version = "1.20.3-1";
  arch = if stdenv.hostPlatform.isAarch64 then "arm64" else "amd64";
  hashes = {
    amd64 = "4c71bb7336a2730a039ee87ed70e518fa004474b73fceaa8be95d04c9920b79c";
    arm64 = "537aff8d4197fbc81676697711196b6caacfe7463f111a2f87dd18caf9eae762";
  };
in
fetchurl {
  url = "https://nvidia.github.io/libnvidia-container/stable/deb/${arch}/nvidia-container-toolkit-base_${version}_${arch}.deb";
  sha256 = hashes.${arch};
}
