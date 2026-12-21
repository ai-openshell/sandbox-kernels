# SPDX-License-Identifier: Apache-2.0
{
  buildGoModule,
  lib,
  nvidia-container-toolkit,
  stdenv,
}:
let
  # Both nixpkgs recipes derive the source URL from finalAttrs.version.
  atLeast =
    version: outputHash: prev:
    lib.optionalAttrs (lib.versionOlder prev.version version) {
      inherit version;
      src = prev.src.overrideAttrs { inherit outputHash; };
    };

  # GO-2026-7038 in encoding/json.
  compiler = nvidia-container-toolkit.go.overrideAttrs (
    atLeast "1.27.5" "sha256-cri6xmlmaxpycG8HA7q/iTbzFhg6/UzcR5rbKlmzR3k="
  );

  # Keep Go's upstream data paths in the guest and retain the toolchain patches.
  storePatches = [
    "iana-etc"
    "mailcap"
    "tzdata"
  ];
  go = compiler.overrideAttrs (prev: {
    patches = builtins.filter (
      patch: !lib.elem (lib.getName (patch.name or "")) storePatches
    ) prev.patches;
    postInstall = ''cp LICENSE "$out/share/go/"'';
  });
  guestToolkit = nvidia-container-toolkit.override {
    buildGoModule = buildGoModule.override { inherit go; };
  };

  # Keep the CDI user namespace fix until nixpkgs catches up.
  toolkit = guestToolkit.overrideAttrs (
    atLeast "1.20.3" "sha256-CJ6mTdzf837/5WmUWe1Z1UR2pAEUf0ckN5THa11SMlY="
  );
  loader = stdenv.cc.bintools.dynamicLinker;
in
toolkit.overrideAttrs (prev: {
  # Use the guest's ldconfig, driver search paths and ELF loader.
  dontPatch = true;
  dontUseAutoAddDriverRunpath = true;
  env = prev.env // {
    NIX_DYNAMIC_LINKER = "/${stdenv.hostPlatform.libDir}/${baseNameOf loader}";
    NIX_DONT_SET_RPATH = 1;
    NIX_NO_SELF_RPATH = 1;
  };
  allowedReferences = [ ];

  outputs = [ "out" ];
  subPackages = [
    "cmd/nvidia-ctk"
    "cmd/nvidia-cdi-hook"
  ];
  postInstall = ''
    install -Dm644 -t "$out/share/licenses/nvidia-container-toolkit" LICENSE THIRD_PARTY_NOTICES.md
    install -Dm644 ${go}/share/go/LICENSE "$out/share/licenses/go/LICENSE"
  '';

  # The build sandbox has neither a GPU nor the loader at its guest path.
  doInstallCheck = true;
  installCheckPhase = ''
    mkdir -p cdi rootfs/usr/lib
    touch rootfs/usr/lib/libcuda.so.1
    printf 'dev, /dev/null\nlib, /usr/lib/libcuda.so.1\n' > devices.csv
    ${loader} "$out/bin/nvidia-ctk" --quiet cdi generate --mode=csv \
      --csv.file="$PWD/devices.csv" --driver-root="$PWD/rootfs" --dev-root=/ \
      --nvidia-cdi-hook-path=/bin/nvidia-cdi-hook --output="$PWD/cdi/nvidia.yaml"
    ${loader} "$out/bin/nvidia-ctk" --quiet cdi list --spec-dir="$PWD/cdi" | grep -Fx nvidia.com/gpu=all

    echo '{"root":{"path":"rootfs"}}' > config.json
    printf '{"bundle":"%s"}' "$PWD" | ${loader} "$out/bin/nvidia-cdi-hook" \
      create-symlinks --link libcuda.so.1::/usr/lib/libcuda.so
    test "$(readlink rootfs/usr/lib/libcuda.so)" = libcuda.so.1
  '';
})
