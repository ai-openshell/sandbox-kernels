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
      linux-lts = pkgs.callPackage ./package.nix { linux = pkgs.linux; };
    in
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        inherit linux-lts;
        linux-lts-config = linux-lts.configfile;
        linux-lts-image = pkgs.callPackage ./image.nix { kernel = linux-lts; };
      };

      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        linux-lts-boot = testLib.boot linux-lts;
      };

      devShells = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        oci = pkgs.mkShellNoCC {
          packages = with pkgs; [
            skopeo
            oras
            jq
            gnutar
          ];
        };
      };
    };
}
