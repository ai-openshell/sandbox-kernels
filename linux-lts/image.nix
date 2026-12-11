# SPDX-License-Identifier: Apache-2.0
{
  stdenv,
  runCommandCC,
  dockerTools,
  kernel,
}:
let
  install =
    {
      x86_64 = ''
        cp ${kernel}/bzImage $out/bzImage
        $STRIP --strip-all -o $out/vmlinux ${kernel.dev}/vmlinux
      '';
      aarch64 = ''
        cp ${kernel}/Image $out/Image
        cp ${kernel}/Image $out/vmlinux
      '';
    }
    .${stdenv.hostPlatform.parsed.cpu.name};

  # The image must hold the kernel files and nothing from the Nix store.
  files = runCommandCC "linux-files" { allowedReferences = [ ]; } ''
    mkdir $out
    ${install}
    cp ${kernel.configfile} $out/vmlinux.config
  '';
in
dockerTools.buildImage {
  name = "sandbox-kernel";
  tag = kernel.version;
  copyToRoot = files;
}
