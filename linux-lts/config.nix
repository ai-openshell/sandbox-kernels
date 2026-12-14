# SPDX-License-Identifier: Apache-2.0
{
  stdenv,
  concatText,
  writeText,
  kernel,
  modules,
  extraFragments,
}:
let
  arch = stdenv.hostPlatform.parsed.cpu.name;
  moduleConfig = writeText "modules.config" (
    if modules then "CONFIG_MODULES=y\n" else "# CONFIG_MODULES is not set\n"
  );
  fragment = concatText "fragment.config" (
    [
      ./common.config
      (./. + "/${arch}.config")
      moduleConfig
    ]
    ++ extraFragments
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

  # Kconfig silently drops an option whose dependencies are not met.
  postBuild = ''
    if grep -E '^(# )?CONFIG_' ${fragment} | grep -vxFf .config; then
      exit 1
    fi
  '';

  installPhase = "cp .config $out";
}
