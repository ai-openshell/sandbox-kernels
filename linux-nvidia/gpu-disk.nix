# SPDX-License-Identifier: Apache-2.0
{
  cryptsetup,
  erofs-utils,
  genimage,
  root,
  runCommand,
}:
runCommand "gpu-disk"
  {
    nativeBuildInputs = [
      cryptsetup
      erofs-utils
      genimage
    ];
    allowedReferences = [ ];
  }
  ''
    # Fix the timestamp and UUID for reproducible images. Use 4 KiB blocks
    # to match dm-verity and 64 KiB clusters for zstd compression.
    mkfs.erofs --all-root -T0 -U00000000-0000-0000-0000-000000000000 \
      -b4096 -zzstd,level=3 -C65536 data ${root}

    # NVRC reads the hash tree at byte zero of partition 2.
    # Omit the random salt to keep the root hash reproducible.
    veritysetup format --no-superblock --salt=- --root-hash-file=digest data hashes
    veritysetup verify --no-superblock --salt=- data hashes "$(cat digest)"

    # Use a fixed MBR signature ("GPU1") and Linux partitions (0x83).
    # Start the EROFS partition at the standard 1 MiB boundary.
    genimage --inputpath . --outputpath "$out" --config /dev/stdin <<'EOF'
    image gpu.img {
      hdimage { disk-signature = 0x47505531 }
      partition data   { image = "data" offset = 1M partition-type = 0x83 }
      partition hashes { image = "hashes" partition-type = 0x83 }
    }
    EOF

    blocks=$(( $(stat -c%s data) / 4096 ))
    echo "root_hash=$(cat digest),salt=-,data_blocks=$blocks,data_block_size=4096,hash_block_size=4096" > "$out/gpu.verity"
  ''
