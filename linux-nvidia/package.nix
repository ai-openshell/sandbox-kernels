# SPDX-License-Identifier: Apache-2.0
{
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
  image = rebuildImage { inherit modulesTree; };
in
symlinkJoin {
  name = "linux-lts-nvidia-${kernel.version}";
  paths = [
    image
    modulesTree
  ];
}
