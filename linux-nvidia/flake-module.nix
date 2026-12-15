# SPDX-License-Identifier: Apache-2.0
{
  perSystem =
    {
      lib,
      pkgs,
      self',
      ...
    }:
    let
      kernel = self'.packages.linux-lts.override {
        modules = true;
        extraFragments = [ ./nvidia.config ];
        archFragments.x86_64 = [ ./x86_64.config ];
      };
      linuxPackages = pkgs.linuxPackagesFor kernel;
    in
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        linux-lts-nvidia = linuxPackages.callPackage ./package.nix { };
      };
    };
}
