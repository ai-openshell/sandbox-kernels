# SPDX-License-Identifier: Apache-2.0
{
  perSystem =
    { lib, pkgs, ... }:
    let
      kernel = pkgs.callPackage ./package.nix { };
    in
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        inherit kernel;
        kernel-config = kernel.configfile;
      };
    };
}
