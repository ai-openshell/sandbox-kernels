# SPDX-License-Identifier: Apache-2.0
{
  stdenv,
  runCommandCC,
  dockerTools,
  kernel,
  tag ? kernel.version,
  extraFiles ? [ ],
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

  files = runCommandCC "linux-files" { allowedReferences = [ ]; } ''
    mkdir $out
    ${install}
    cp ${kernel.configfile} $out/vmlinux.config
  '';
in
dockerTools.buildImage {
  name = "sandbox-kernel";
  inherit tag;
  copyToRoot = [ files ] ++ extraFiles;
}
