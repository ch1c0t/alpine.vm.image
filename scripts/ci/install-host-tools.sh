#!/bin/sh
set -eu

sudo apt-get update
sudo apt-get install -y \
  qemu-utils \
  fdisk \
  e2fsprogs \
  dosfstools

sudo modprobe nbd max_part=16
