# SPDX-License-Identifier: Apache-2.0
{
  lib,
  stdenv,
  buildLinux,
  linux,
}:
let
  inherit (lib.kernel) yes no;

  common = {
    PRINTK = yes;
    TTY = yes;
    BINFMT_ELF = yes;
    CORE_DUMP_DEFAULT_ELF_HEADERS = no;

    # Guests never load modules; everything is built in.
    MODULES = no;
  };

  x86_64 = {
    SERIAL_8250 = yes;
    SERIAL_8250_CONSOLE = yes;
    SERIAL_8250_DEPRECATED_OPTIONS = no;
  };

  aarch64 = {
    SERIAL_AMBA_PL011 = yes;
    SERIAL_AMBA_PL011_CONSOLE = yes;
  };
in
(buildLinux {
  inherit (linux) src version;
  defconfig = "allnoconfig";
  enableCommonConfig = false;
  autoModules = false;
  structuredExtraConfig =
    common // { inherit x86_64 aarch64; }.${stdenv.hostPlatform.parsed.cpu.name};
}).configfile
