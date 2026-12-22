#!/bin/sh
set -eu

sudo apt-get update
sudo apt-get install -y --no-install-recommends \
  qemu-utils \
  qemu-system-x86 \
  ovmf \
  fdisk \
  e2fsprogs \
  dosfstools

if [ "${QEMU_VIDEO:-0}" = 1 ]; then
  sudo apt-get install -y --no-install-recommends \
    qemu-system-gui xvfb ffmpeg
fi

sudo modprobe nbd max_part=16
