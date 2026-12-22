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

sudo modprobe nbd max_part=16
