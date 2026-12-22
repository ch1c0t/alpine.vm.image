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
  services: {}
  console_font: null
  initfs_features: [kms, scsi, virtio]
apk: apk
keys_dir: /etc/apk/keys
state_dir: ~/.local/state/alpine.vm.image/runs
```

BIOS images default to a partitionless filesystem. Set
`image.partition: true` to use GPT with one BIOS-bootable partition.
That layout installs Syslinux's GPT MBR boot code. UEFI images always
use GPT with an EFI system partition and a root partition. The image
installs EDK2 Shell as the fallback EFI loader; it executes startup.nsh
to start the Alpine kernel.

Build runs preserve the YAML configuration and command log in
a unique state directory. The build requires root privileges.

## Guest integration

The CI images include `qemu-guest-agent`, its OpenRC integration,
and `font-terminus`. The agent is enabled in the `default` runlevel.
Set `alpine.services` to map OpenRC runlevels to service names.

Set `alpine.console_font: ter-124n` to configure the Terminus 12x24
normal font. This writes `consolefont="ter-124n"` to
`/etc/conf.d/consolefont` and enables `consolefont` in the `boot`
runlevel. OpenRC expects the font name without `.psf.gz`; the
corresponding file is `/usr/share/consolefonts/ter-124n.psf.gz`.

The image builder loads the `virtio_console` module and configures
`GA_PATH` to discover the matching channel under
`/sys/class/virtio-ports`. It uses the corresponding `/dev/vport*`
device directly, avoiding dependence on the udev-created
`/dev/virtio-ports/` alias that minimal Alpine installations do not
provide by default.

When running an image with QEMU, attach the guest-agent virtio-serial
port to make the agent available to the host:

```sh
-chardev socket,path=/tmp/qga.sock,server=on,wait=off,id=qga0 \
-device virtio-serial-pci \
-device virtserialport,chardev=qga0,name=org.qemu.guest_agent.0
```

With `socat` installed on the host, synchronize the protocol and
send `guest-ping`:

```sh
printf '%b' '\377{"execute":"guest-sync-delimited","arguments":{"id":1}}\n{"execute":"guest-ping"}\n' | \
  socat - UNIX-CONNECT:/tmp/qga.sock
```

CI boots all three images and checks the same `guest-ping` command.
The kernel sends boot output to both the VGA console and ttyS0.
CI retains QEMU logs, serial logs, and structured guest-agent data
as diagnostic artifacts. Set the repository Actions variable
`QEMU_VIDEO=1` to additionally record the display using Xvfb and
FFmpeg. QEMU settings and image variants are in
`ci/qemu-guest-agent.yml`.

## CI

The CI is split into reusable workflows for compilation and specs,
shell/Node.js checks, image builds, and PR artifact publication.
The three image builds run in parallel and use Alpine 3.25.

For the job graph, validation steps, artifact retention, and PR
publication conditions, see the
[CI workflow documentation](docs/ci.md).

Each successful image job uploads an artifact retained for seven days:

| Scenario | Artifact | Image |
|---|---|---|
| BIOS | `alpine-vm-image-bios` | `alpine-bios.qcow2` |
| BIOS + GPT | `alpine-vm-image-bios-gpt` | `alpine-bios-gpt.qcow2` |
| UEFI | `alpine-vm-image-uefi` | `alpine-uefi.qcow2` |

Download an artifact from the workflow run's **Artifacts** section,
or use the GitHub CLI. Replace `RUN_ID` with the Actions run ID:

```sh
gh run download RUN_ID \
  --repo ch1c0t/alpine.vm.image \
  --name alpine-vm-image-bios
gh run download RUN_ID \
  --repo ch1c0t/alpine.vm.image \
  --name alpine-vm-image-bios-gpt
gh run download RUN_ID \
  --repo ch1c0t/alpine.vm.image \
  --name alpine-vm-image-uefi
```

## Testing images with QEMU

Install QEMU. For UEFI testing, also install OVMF:

```sh
sudo apt install qemu-system-x86 ovmf
```

The BIOS images use SeaBIOS, which QEMU supplies by default.

**BIOS without GPT:**

```sh
qemu-system-x86_64 \
  -m 2G \
  -smp 2 \
  -boot order=c \
  -drive file=alpine-bios.qcow2,format=qcow2,if=virtio \
  -nic user,model=virtio-net-pci
```

**BIOS with GPT:**

```sh
qemu-system-x86_64 \
  -m 2G \
  -smp 2 \
  -boot order=c \
  -drive file=alpine-bios-gpt.qcow2,format=qcow2,if=virtio \
  -nic user,model=virtio-net-pci
```

**UEFI:**

Ubuntu's `ovmf` package provides matching 4 MiB CODE and VARS
firmware files. Adjust these paths on other distributions:

```sh
OVMF_CODE=/usr/share/OVMF/OVMF_CODE_4M.fd
OVMF_VARS=/usr/share/OVMF/OVMF_VARS_4M.fd
cp "$OVMF_VARS" ./OVMF_VARS.fd

qemu-system-x86_64 \
  -m 2G \
  -smp 2 \
  -drive if=pflash,format=raw,unit=0,readonly=on,file="$OVMF_CODE" \
  -drive if=pflash,format=raw,unit=1,file=OVMF_VARS.fd \
  -drive file=alpine-uefi.qcow2,format=qcow2,if=ide \
  -nic user,model=virtio-net-pci
```

Keep the writable `OVMF_VARS.fd` for a test session. To reset
UEFI firmware settings, recreate it from the VARS template. Do not
write guest firmware variables into the packaged template.

Add `-enable-kvm` to the commands when KVM is available on the host.
