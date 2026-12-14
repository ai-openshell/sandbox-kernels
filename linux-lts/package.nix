# SPDX-License-Identifier: Apache-2.0
{
  lib,
  callPackage,
  linux,
  linuxManualConfig,
  modules ? false,
  extraFragments ? [ ],
}:
# The config is generated with the toolchain of the kernel it configures.
lib.fix (
  kernel:
  linuxManualConfig {
    inherit (linux) version src;
    configfile = callPackage ./config.nix { inherit kernel modules extraFragments; };
    buildDTBs = false;
  }
)
