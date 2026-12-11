# SPDX-License-Identifier: Apache-2.0
{
  stdenv,
  concatText,
  kernel,
}:
let
  arch = stdenv.hostPlatform.parsed.cpu.name;
  fragment = concatText "fragment.config" [
    ./common.config
    (./. + "/${arch}.config")
  ];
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

  # Kconfig silently drops an option whose dependencies are not met.
  postBuild = ''
    if grep -E '^(# )?CONFIG_' ${fragment} | grep -vxFf .config; then
      exit 1
    fi
  '';

  installPhase = "cp .config $out";
}
