# SPDX-License-Identifier: Apache-2.0
{
  lib,
  stdenv,
  runCommandCC,
  dockerTools,
  kernel,
  tag ? kernel.version,
  fromImage ? null,
}:
let
  vmlinux = if kernel ? modulesTree then "${kernel}/vmlinux" else "${kernel.dev}/vmlinux";
  install =
    {
      x86_64 = ''
        cp ${kernel}/bzImage $out/bzImage
        $STRIP --strip-all -o $out/vmlinux ${vmlinux}
      '';
      aarch64 = ''
        cp ${kernel}/Image $out/Image
        cp ${kernel}/Image $out/vmlinux
      '';
    }
    .${stdenv.hostPlatform.parsed.cpu.name};

  # The image must hold the kernel files and nothing from the Nix store.
  files = runCommandCC "linux-files" { allowedReferences = [ ]; } (
    ''
      mkdir $out
      ${install}
      cp ${kernel.configfile} $out/vmlinux.config
    ''
    + lib.optionalString (kernel ? modulesTree) ''
      cp -rL ${kernel.modulesTree}/lib $out/lib
    ''
  );
in
dockerTools.buildImage {
  name = "sandbox-kernel";
  inherit tag fromImage;
  copyToRoot = files;
}
