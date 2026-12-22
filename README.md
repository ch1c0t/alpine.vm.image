# alpine.vm.image

A Crystal implementation of an Alpine Linux VM image builder.

## Build

Install Crystal 1.22, QEMU, NBD, filesystem utilities, APK keys,
and the Ruby dependencies used for source generation.
Docker is optional and is only needed for containerized ISO builds.

~~~sh
bundle install
shards install
bundle exec rake
crystal spec
bundle exec rspec
~~~

## Configuration

The program accepts one YAML file. Disk-image configurations retain the
existing format. ISO configurations add a top-level `iso:` section.

~~~sh
cp config.example.yml image.yml
alpine.vm.image image.yml

cp examples/alpine-virt-qga.yml qga.yml
alpine.vm.image validate qga.yml
alpine.vm.image qga.yml
~~~

ISO builds run Alpine's `mkimage.sh`. Set `iso.runtime` to `native`,
`docker`, or `auto` (the default). Auto selects native execution on
Alpine Linux and Docker on other hosts. Docker mode uses
`iso.container_image`.

Native mode requires an Alpine host with the build tools installed.
For example:

~~~sh
doas apk add --no-cache alpine-sdk alpine-conf git grub-efi mtools \
  squashfs-tools syslinux xorriso
~~~

Native mode does not install packages or add signing keys to the host.
Each run gets an isolated HOME and abuild key under its run directory.
Docker mode uses the same build script and key isolation in the container.
Both modes need network access to fetch aports and Alpine packages.

The configuration selects the aports branch, Alpine release tag,
architecture, Virt profile, packages, OpenRC services, output directory,
and checksum generation. The builder generates a profile and apkovl
overlay from YAML; it does not pass YAML to `mkimage.sh` (its `--yaml`
option generates release metadata).

The builder stores the generated profile, overlay, build script,
configuration, log, and report in a unique state directory. The
`latest` symlink points to the most recently created run. The final
ISO and checksums are written to `iso.output_dir`.

For QEMU Guest Agent, configure both packages and the default runlevel
service. The ISO overlay adds `virtio_console` to `/etc/modules` and
configures the guest-agent device path by discovering the virtio-serial
port, matching the disk-image builder's QGA setup.

## Disk-image configuration

~~~yaml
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
  services: {}
  console_font: null
  initfs_features: [kms, scsi, virtio]
apk: apk
keys_dir: /etc/apk/keys
state_dir: ~/.local/state/alpine.vm.image/runs
~~~

BIOS images default to a partitionless filesystem. Set
`image.partition: true` to use GPT with one BIOS-bootable partition.
UEFI images always use GPT with an EFI system partition and a root
partition. The image installs EDK2 Shell as the fallback EFI loader;
it executes startup.nsh to start the Alpine kernel.

## ISO configuration

See [examples/alpine-virt-qga.yml](examples/alpine-virt-qga.yml) for a
complete configuration that builds an Alpine 3.25 Virt ISO with QEMU
Guest Agent installed and enabled at boot.

## Guest integration

The disk-image builder supports `qemu-guest-agent`, its OpenRC
integration, and `font-terminus`. The agent is enabled in the
`default` runlevel. Set `alpine.services` to map OpenRC runlevels to
service names.

Set `alpine.console_font: ter-124n` to configure the Terminus 12x24
normal font. This writes `consolefont="ter-124n"` to
`/etc/conf.d/consolefont` and enables `consolefont` in the
`boot` runlevel. OpenRC expects the font name without `.psf.gz`;
the corresponding file is `/usr/share/consolefonts/ter-124n.psf.gz`.

The image builder loads the `virtio_console` module and configures
`GA_PATH` to discover the matching channel under
`/sys/class/virtio-ports`. It uses the corresponding `/dev/vport*`
device directly, avoiding dependence on the udev-created
`/dev/virtio-ports/` alias that minimal Alpine installations do not
provide by default.

When running an image with QEMU, attach the guest-agent virtio-serial
port to make the agent available to the host:

~~~sh
-chardev socket,path=/tmp/qga.sock,server=on,wait=off,id=qga0 \
-device virtio-serial-pci \
-device virtserialport,chardev=qga0,name=org.qemu.guest_agent.0
~~~

## CI

The CI is split into reusable workflows for compilation and specs,
shell/Node.js checks, image builds, and PR artifact publication.
