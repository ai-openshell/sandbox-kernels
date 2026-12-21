<!-- SPDX-License-Identifier: Apache-2.0 -->

# sandbox-kernel
Shared OpenShell guest kernel for desktop and Kubernetes microVMs

## NVIDIA guest

`nix build .#linux-lts-nvidia-image` bundles the kernel with `gpu.img` and
`gpu.verity`. The disk contains the matching signed modules, firmware, driver
libraries and CDI tools. The kernel and module tree are also available locally
with `nix build .#linux-lts-nvidia`. The CDI tools require glibc 2.34 or newer
in the guest.

For NVRC, attach `gpu.img` read-only as a virtio block device with serial
`extension-gpu`. Append `kata.extension.gpu.verity_params=<contents of gpu.verity>`
to the kernel command line. Verify the OCI image before trusting the root hash.
