# SPDX-License-Identifier: Apache-2.0
{
  perSystem =
    { pkgs, ... }:
    {
      _module.args.testLib = rec {
        init = pkgs.callPackage ./init.nix { };
        boot = kernel: pkgs.callPackage ./boot.nix { inherit init kernel; };
      };
    };
}
