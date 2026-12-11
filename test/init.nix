# SPDX-License-Identifier: Apache-2.0
{
  runCommandCC,
  glibc,
}:
runCommandCC "init" { buildInputs = [ glibc.static ]; } ''
  $CC -static -o $out ${./init.c}
''
