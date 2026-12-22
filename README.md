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

UEFI images use GPT and an EFI system partition.
BIOS images use a partitionless filesystem.

Build runs preserve the YAML configuration and command log in
a unique state directory. The build requires root privileges.
