# SPDX-License-Identifier: Apache-2.0
{
  lib,
  callPackage,
  linux,
  linuxManualConfig,
  modules ? false,
  extraFragments ? [ ],
  archFragments ? { },
}:
# The config is generated with the toolchain of the kernel it configures.
lib.fix (
  kernel:
  linuxManualConfig {
    inherit (linux) version src;
    # nixpkgs needs this at evaluation time to build Module.symvers.
    config = lib.optionalAttrs modules { CONFIG_MODULES = "y"; };
    configfile = callPackage ./config.nix {
      inherit
        kernel
        modules
        extraFragments
        archFragments
        ;
    };
    buildDTBs = false;
  }
)
