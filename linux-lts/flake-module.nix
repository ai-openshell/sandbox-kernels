# SPDX-License-Identifier: Apache-2.0
{
  perSystem =
    {
      lib,
      pkgs,
      testLib,
      ...
    }:
    let
      linux-lts = pkgs.callPackage ./package.nix { };
    in
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        inherit linux-lts;
        linux-lts-config = linux-lts.configfile;
      };

      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        linux-lts-boot = testLib.boot linux-lts;
      };
    };
}
