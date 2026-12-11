# SPDX-License-Identifier: Apache-2.0
{
  stdenv,
  runCommand,
  e2fsprogs,
  qemu_test,
  init,
  kernel,
}:
let
  vm =
    {
      x86_64 = {
        qemu = "qemu-system-x86_64 -M microvm";
        image = "bzImage";
        cmdline = "console=ttyS0";
      };
      aarch64 = {
        qemu = "qemu-system-aarch64 -M virt";
        image = "Image";
        cmdline = "console=ttyAMA0";
      };
    }
    .${stdenv.hostPlatform.parsed.cpu.name};

  rootfs = runCommand "rootfs.ext4" { nativeBuildInputs = [ e2fsprogs ]; } ''
    install -D ${init} root/init
    mkfs.ext4 -q -d root $out 16M
  '';
in
runCommand "boot-test" { nativeBuildInputs = [ qemu_test ]; } ''
  timeout 30 ${vm.qemu} -cpu max -m 128 \
    -nodefaults -no-user-config -display none -serial stdio -no-reboot \
    -drive id=root,file=${rootfs},format=raw,if=none,readonly=on \
    -device virtio-blk-device,drive=root \
    -kernel ${kernel}/${vm.image} \
    -append "${vm.cmdline} root=/dev/vda ro init=/init panic=-1" \
    | tee $out
  grep -q "init reached" $out
''
