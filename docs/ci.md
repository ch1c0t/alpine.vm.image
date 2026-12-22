# CI workflow

The CI entry point is
[.github/workflows/ci.yml](../.github/workflows/ci.yml). It runs on
pushes to main and on pull requests. Each job implementation lives in
a reusable workflow.

## Job graph

```mermaid
flowchart TD
    test --> build[build-images]
    scripts[check-scripts] --> build
    test --> publish[publish-images]
    scripts --> publish
    build --> publish
```

The three image builds run in parallel. Image publication runs only
after all prerequisites succeed and only for same-repository PRs.

## Jobs

### test

This job installs Crystal 1.22 and Ruby 3.3, installs dependencies,
builds the executable, runs Crystal and Ruby specs, and uploads the
executable for the image matrix.

### check-scripts

This job checks shell syntax, all Ruby CI scripts, and JavaScript
syntax. Ruby specs also test QEMU command construction and its
headless and video display modes.

### build-images

Each matrix job downloads the executable, installs QEMU and image
tools, sets up the Alpine 3.25 APK keyring, builds its image, changes
the root-owned image to the runner user, and verifies its layout and
guest configuration.

It then boots the image under QEMU and tests the guest agent.
Serial output is always captured to serial.log. QEMU stdout and
stderr are captured to qemu.log. diagnostics.json records image
ownership, the QEMU command, test result, and guest-agent information
collected through QGA when it responds.

The guest boot configuration enables console output on ttyS0.
BIOS images configure serial_port and serial_baud in
/etc/update-extlinux.conf. UEFI images pass console=ttyS0,115200
through startup.nsh. UEFI images also install edk2-shell at
EFI/BOOT/BOOTX64.EFI. OVMF launches this fallback EFI application,
which executes startup.nsh and starts the Alpine kernel. This avoids
assuming that firmware provides an internal EFI Shell.

Diagnostics are uploaded on both success and failure:
qemu-diagnostics-bios, qemu-diagnostics-bios-gpt, and
qemu-diagnostics-uefi. Each contains qemu.log, serial.log, and
diagnostics.json. When video recording is enabled, it also contains
recording.mkv, ffmpeg.log, and xvfb.log.

Video recording is disabled by default. Set the repository Actions
variable QEMU_VIDEO to 1 to enable Xvfb, FFmpeg, and QEMU's GTK
display backend. Optional packages are installed only in that case.
Video can show firmware and bootloader screens not sent to serial.

The matrix scenarios are:

| Scenario | Configuration | Image | Expected layout |
|---|---|---|---|
| BIOS without GPT | ci/bios.yml | alpine-bios.qcow2 | ext4 on image device |
| BIOS with GPT | ci/bios-gpt.yml | alpine-bios-gpt.qcow2 | GPT, bootable BIOS partition, ext4 |
| UEFI | ci/uefi.yml | alpine-uefi.qcow2 | GPT, EFI vfat partition, ext4 root |

### publish-images

This job runs only for same-repository pull requests after all tests
and image builds succeed. It verifies metadata and artifacts, then
publishes download links and checksums in a PR comment.

## Diagnosing failures

- If test fails, inspect the failing build or spec.
- If check-scripts fails, run scripts/ci/check-scripts.sh locally.
- If image verification fails, inspect qemu-img, qemu-nbd,
  sfdisk, blkid, and the mounted image configuration.
- If QEMU exits before the guest agent responds, inspect the
  scenario's qemu.log and serial.log. diagnostics.json contains
  the QEMU command and image ownership. Set QEMU_VIDEO=1 to
  capture firmware and graphical boot output in recording.mkv.
- If guest-ping succeeds but a diagnostic command is unsupported,
  its error is recorded without failing the guest-agent test.
- If publish-images is skipped, check prerequisite jobs and confirm
  the PR originates from this repository.
