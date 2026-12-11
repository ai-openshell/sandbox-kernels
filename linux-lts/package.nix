# SPDX-License-Identifier: Apache-2.0
{
  callPackage,
  linux,
  linuxManualConfig,
}:
linuxManualConfig {
  inherit (linux) version src;
  configfile = callPackage ./config.nix { };
  buildDTBs = false;
}
