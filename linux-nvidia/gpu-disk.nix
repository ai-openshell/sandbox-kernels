# SPDX-License-Identifier: Apache-2.0
{
  cryptsetup,
  erofs-utils,
  root,
  runCommand,
  util-linux,
}:
runCommand "gpu-disk"
  {
    nativeBuildInputs = [
      cryptsetup
      erofs-utils
      util-linux
    ];
    allowedReferences = [ ];
  }
  ''
    mkdir "$out"
    mkfs.erofs --all-root -T0 -U00000000-0000-0000-0000-000000000000 \
      -b4096 -zzstd,level=3 -C65536 data ${root}
    veritysetup format --no-superblock --salt=- --root-hash-file=digest data hashes
    veritysetup verify --no-superblock --salt=- data hashes "$(cat digest)"

    # NVRC expects the filesystem on partition 1 and its hash tree on partition 2.
    # Align to 4 KiB so even a hash tree smaller than 1 MiB fits.
    blocks=$(( $(stat -c%s data) / 4096 ))
    sectors=$((blocks * 8))
    { head -c 1M /dev/zero; cat data hashes; } > "$out/gpu.img"
    sfdisk --wipe-partitions never "$out/gpu.img" <<EOF
    label: dos
    label-id: 0x47505531
    grain: 4096
    start=2048, size=$sectors
    start=$((2048 + sectors))
    EOF
    echo "root_hash=$(cat digest),salt=-,data_blocks=$blocks,data_block_size=4096,hash_block_size=4096" > "$out/gpu.verity"
  ''
