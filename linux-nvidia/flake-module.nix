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
        linux =
          pkgs.linux
          // lib.optionalAttrs pkgs.stdenv.hostPlatform.isAarch64 {
            src = pkgs.applyPatches {
              inherit (pkgs.linux) src;
              postPatch = "cat ${./Kconfig} >> Kconfig";
            };
          };
        modules = true;
        extraFragments = [ ./nvidia.config ];
        archFragments.aarch64 = [ ./aarch64.config ];
        archFragments.x86_64 = [ ./x86_64.config ];
      };
      linuxPackages = pkgs.linuxPackagesFor kernel;
      linux-lts-nvidia = linuxPackages.callPackage ./package.nix { };
    in
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        inherit linux-lts-nvidia;
        linux-lts-nvidia-image = pkgs.callPackage ./driver-image.nix {
          kernel = linux-lts-nvidia;
          driver = linuxPackages.nvidiaPackages.stable;
        };
      };

      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        linux-lts-nvidia-boot = testLib.boot linux-lts-nvidia;
      };
    };
}
