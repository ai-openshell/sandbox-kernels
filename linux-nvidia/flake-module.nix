# SPDX-License-Identifier: Apache-2.0
{
  perSystem =
    {
      lib,
      pkgs,
      self',
      testLib,
      ...
    }:
    let
      kernel = self'.packages.linux-lts.override {
        modules = true;
        extraFragments = [ ./nvidia.config ];
        archFragments.x86_64 = [ ./x86_64.config ];
      };
      linuxPackages = pkgs.linuxPackagesFor kernel;
      linux-lts-nvidia = linuxPackages.callPackage ./package.nix { };
    in
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        inherit linux-lts-nvidia;
        linux-lts-nvidia-image = pkgs.callPackage ../linux/image.nix {
          kernel = linux-lts-nvidia;
          tag = "${kernel.version}-nvidia-${linuxPackages.nvidiaPackages.stable.version}";
        };
      };

      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        linux-lts-nvidia-boot = testLib.boot linux-lts-nvidia;
      };
    };
}
