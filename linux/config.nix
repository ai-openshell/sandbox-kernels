# SPDX-License-Identifier: Apache-2.0
{
  stdenv,
  concatText,
  writeText,
  kernel,
  modules,
  extraFragments,
  archFragments,
}:
let
  arch = stdenv.hostPlatform.parsed.cpu.name;
  moduleConfig = writeText "modules.config" (
    if modules then "CONFIG_MODULES=y\n" else "# CONFIG_MODULES is not set\n"
  );
  fragment = concatText "fragment.config" (
    [
      ./base.config
      ./isolation.config
      ./virtio.config
      ./security.config
      ./hardening.config
      ./bpf.config
      (./. + "/${arch}.config")
      moduleConfig
    ]
    ++ extraFragments
    ++ (archFragments.${arch} or [ ])
  );
in
stdenv.mkDerivation {
  pname = "linux-config";
  inherit (kernel)
    version
    src
    depsBuildBuild
    nativeBuildInputs
    ;

  __structuredAttrs = true;
  strictDeps = true;

  postPatch = "patchShebangs scripts";

  makeFlags = kernel.commonMakeFlags ++ [ "KCONFIG_ALLCONFIG=${fragment}" ];
  buildFlags = [ "allnoconfig" ];

  # Kconfig silently drops an option whose dependencies are not met, and
  # another option can select one that the fragment turns off.
  postBuild = ''
    if grep '^CONFIG_' ${fragment} | grep -vxFf .config; then
      exit 1
    fi
    if sed -n 's/^# \(CONFIG_.*\) is not set$/\1=/p' ${fragment} | grep -Ff - .config; then
      exit 1
    fi
  '';

  installPhase = "cp .config $out";
}
