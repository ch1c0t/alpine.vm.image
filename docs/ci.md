# CI workflow

The CI entry point is
[`.github/workflows/ci.yml`](../.github/workflows/ci.yml). It runs on
pushes to `main` and on pull requests. The entry point keeps the trigger
and dependency graph in one place; each job's implementation lives in a
reusable workflow.

## Job graph

```mermaid
flowchart TD
    test --> build[build-images]
    scripts[check-scripts] --> build
    test --> publish[publish-images]
    scripts --> publish
    build --> publish
```

The three image builds are a matrix inside `build-images` and run in
parallel. `publish-images` runs only after all three prerequisite jobs
succeed, and only for a pull request whose head branch is in this
repository.

## Jobs

### `test`

Implementation:
[`.github/workflows/test.yml`](../.github/workflows/test.yml).

This job runs on Ubuntu and:

1. Installs Crystal 1.22 and Ruby 3.3.
2. Installs Shards dependencies.
3. Builds the executable with `bundle exec rake`.
4. Runs the Crystal specs with `crystal spec`.
5. Runs the Ruby specs with `bundle exec rspec`.
6. Uploads `bin/alpine.vm.image` as the
   `alpine-vm-image` artifact.

The executable artifact is retained for one day. The image-build jobs
download it instead of rebuilding the Crystal project for each image.

### `check-scripts`

Implementation:
[`.github/workflows/check-scripts.yml`](../.github/workflows/check-scripts.yml).

This job runs `scripts/ci/check-scripts.sh`. It checks shell syntax
with `sh -n` for each `scripts/ci/*.sh` file, Ruby syntax with
`ruby -c` for the QEMU guest-agent test, and JavaScript syntax with
`node --check` for the PR-comment script and its helper modules.

This is a syntax check, not a shell or JavaScript test suite.

### `build-images`

Implementation:
[`.github/workflows/build-images.yml`](../.github/workflows/build-images.yml).

This job waits for both `test` and `check-scripts`. Its matrix has
`fail-fast: false`, so a failing image does not cancel the other
scenarios.

Every matrix entry:

1. Downloads the executable produced by `test`.
2. Installs the QEMU image, partition, and filesystem tools.
3. Enables the NBD kernel module used to inspect disk images.
4. Sets up the Alpine 3.25 APK keyring and an `apk` wrapper backed by
   an Alpine 3.25 Docker container.
5. Runs the image builder with the scenario's YAML file.
6. Verifies the image format and partition/filesystem layout.
7. Boots the image under QEMU and tests the guest agent.
8. Records image metadata and uploads the image and metadata artifacts.

All three scenarios install `qemu-guest-agent`,
`qemu-guest-agent-openrc`, and `font-terminus`. The agent is enabled
in the `default` runlevel. The `ter-124n` console font is configured
and the OpenRC `consolefont` service is enabled in `boot`.

The matrix scenarios are:

| Scenario | Configuration | Image | Expected layout |
|---|---|---|---|
| BIOS without GPT | `ci/bios.yml` | `alpine-bios.qcow2` | ext4 on the image device |
| BIOS with GPT | `ci/bios-gpt.yml` | `alpine-bios-gpt.qcow2` | GPT, BIOS-bootable partition, ext4 |
| UEFI | `ci/uefi.yml` | `alpine-uefi.qcow2` | GPT, EFI vfat partition, ext4 root |

The verifier also mounts the image root filesystem read-only and
checks the APK package database, service links, Terminus font file,
and console-font configuration.

The runtime boot test is configured separately in
`ci/qemu-guest-agent.yml`. That file defines each image variant,
QEMU memory and CPU settings, UEFI firmware paths, timeouts, and
the guest-agent channel and commands. Each matrix job boots its own
image and sends `guest-ping` over the configured virtio-serial port.
The test sends `guest-sync-delimited` first to synchronize the
protocol stream. Failed tests upload their QEMU log.
The image configuration also loads Alpine's `virtio_console` kernel
module and resolves `GA_PATH` from the virtio-port name in sysfs.
This uses the actual `/dev/vport*` node rather than relying on the
udev-created `/dev/virtio-ports/` alias, which minimal Alpine systems
do not create by default.

The verifier first checks the declared format with `qemu-img info`,
then attaches the image to `/dev/nbd15`. It checks the partition
table with `sfdisk` and filesystem types with `blkid`. For BIOS
with GPT, it also checks the `LegacyBIOSBootable` partition flag.
For UEFI, it checks that partition 1 is vfat and partition 2 is ext4.

The metadata JSON records the scenario name, image filename, format,
layout, size in bytes, and SHA-256 checksum. Each image and its
metadata are uploaded as separate artifacts and retained for seven
days. Artifact names are listed below.

Each generated image must pass both structural verification and its
QEMU boot/guest-agent test before it is uploaded. The QEMU commands
in the [README](../README.md#testing-images-with-qemu) remain useful
for interactive manual testing.

### `publish-images`

Implementation:
[`.github/workflows/publish-images.yml`](../.github/workflows/publish-images.yml),
with comment logic in
[`scripts/ci/comment-images.js`](../scripts/ci/comment-images.js).

This job is limited to pull requests opened from a branch in this
repository. It needs `test`, `check-scripts`, and `build-images`
to succeed, and has permission to write pull-request comments.
It is skipped on pushes to `main` and on pull requests from forks.

The job downloads all three metadata artifacts, then checks that the
metadata matches the expected scenario, image, format, and layout. It
also checks the reported size and SHA-256 value, and confirms that
the corresponding image artifacts exist and have not expired.

It creates or updates one bot comment on the pull request. The comment
contains links to the three image artifacts, image sizes, SHA-256
checksums, QEMU testing instructions, download commands, and the
tested merge commit and pull-request head. A marker in the comment
body lets later runs update the existing comment instead of adding
another one.

## Artifacts

| Artifact | Contents | Retention |
|---|---|---:|
| `alpine-vm-image` | Built `bin/alpine.vm.image` executable | 1 day |
| `alpine-vm-image-bios` | BIOS image without GPT | 7 days |
| `alpine-vm-image-bios-gpt` | BIOS image with GPT | 7 days |
| `alpine-vm-image-uefi` | UEFI image | 7 days |
| `alpine-vm-image-metadata-bios` | BIOS image metadata JSON | 7 days |
| `alpine-vm-image-metadata-bios-gpt` | BIOS/GPT image metadata JSON | 7 days |
| `alpine-vm-image-metadata-uefi` | UEFI image metadata JSON | 7 days |

Download artifacts from the **Artifacts** section of a workflow run, or
use `gh run download` as shown in the README. The PR comment links
directly to the image artifacts.

## Diagnosing failures

- **`test` fails:** inspect the first failing build or spec step.
  Reproduce locally with the commands in the README's Build section.
- **`check-scripts` fails:** run
  `scripts/ci/check-scripts.sh` locally. The output identifies the
  shell or JavaScript file with invalid syntax.
- **One image matrix entry fails:** inspect that scenario's log first.
  Its YAML file is in `ci/`; host-tool setup, APK setup, image
  creation, and image verification are separate steps.
- **Image verification fails:** check the `qemu-img`, `qemu-nbd`,
  `sfdisk`, or `blkid` output. A successful build command alone
  does not mean the image passed its format and layout checks.
- **QEMU guest-agent test fails:** inspect the failed matrix job and
  download its `qemu-guest-agent-log-*` artifact. Check the boot
  timeout, firmware paths, and socket settings in
  `ci/qemu-guest-agent.yml`.
- **`publish-images` is skipped:** this is expected for a push to
  `main` or a pull request from a fork. For a same-repository pull
  request, confirm that all prerequisite jobs succeeded.
- **The PR comment step fails:** check that all three image and
  metadata artifacts were uploaded in the same workflow run and
  have not expired. The publisher treats missing or expired artifacts
  and inconsistent metadata as errors.
