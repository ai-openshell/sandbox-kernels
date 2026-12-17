# SPDX-License-Identifier: Apache-2.0
{
  lib,
  kernel,
  nvidiaPackages,
  aggregateModules,
  rebuildImage,
  symlinkJoin,
}:
let
  gpu = nvidiaPackages.stable.open.overrideAttrs {
    NV_KERNEL_MODULES = "nvidia nvidia-uvm";
  };
  modulesTree = aggregateModules [
    kernel.modules
    gpu
  ];
  image = (rebuildImage { inherit modulesTree; }).overrideAttrs {
    # The original vmlinux lacks the module certificates inserted by rebuildImage.
    postInstall = lib.optionalString kernel.stdenv.hostPlatform.isx86_64 ''
      cp vmlinux $out/vmlinux
    '';
  };
in
symlinkJoin {
  name = "linux-lts-nvidia-${kernel.version}";
  passthru = {
    inherit (kernel) configfile version;
    inherit modulesTree;
  };
  paths = [
    image
    modulesTree
  ];
}
