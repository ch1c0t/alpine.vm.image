# alpine.vm.image

A Crystal implementation of an Alpine Linux VM image builder.

## Build

Install Crystal 1.22, QEMU, NBD, filesystem utilities, APK keys,
and the Ruby dependencies used for source generation.

```sh
bundle install
shards install
bundle exec rake
crystal spec
bundle exec rspec
```

## Configuration

The program accepts one YAML file. It has no build-option flags.

```sh
cp config.example.yml image.yml
# Edit image.yml, then run:
alpine.vm.image image.yml
```

Example configuration:

```yaml
image:
  path: alpine.qcow2
  format: qcow2
  size: 2G
  rootfs: ext4
  boot_mode: BIOS
  partition: false
  overwrite: false
alpine:
  arch: x86_64
  branch: latest-stable
  mirror: https://dl-cdn.alpinelinux.org/alpine
  kernel: virt
  packages: []
  initfs_features: [kms, scsi, virtio]
apk: apk
keys_dir: /etc/apk/keys
state_dir: ~/.local/state/alpine.vm.image/runs
```

BIOS images default to a partitionless filesystem. Set
`image.partition: true` to use GPT with one BIOS-bootable partition.
That layout installs Syslinux's GPT MBR boot code. UEFI images always
use GPT with an EFI system partition and a root partition.

Build runs preserve the YAML configuration and command log in
a unique state directory. The build requires root privileges.

## CI

The CI builds the executable once, runs both spec suites, and then
tests BIOS, BIOS/GPT, and UEFI images in parallel. The image scenarios
use Alpine 3.25. Scripts under `scripts/ci` prepare host tools,
configure APK, and verify the resulting disk layout.
