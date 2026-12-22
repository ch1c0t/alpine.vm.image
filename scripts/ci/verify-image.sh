#!/bin/sh
set -eu

if [ "$#" -ne 3 ]; then
  echo "Usage: verify-image.sh IMAGE FORMAT LAYOUT" >&2
  exit 2
fi

image=$1
format=$2
layout=$3
device=/dev/nbd15

if [ ! -f "$image" ]; then
  echo "Image does not exist: $image" >&2
  exit 1
fi

qemu-img info "$image" | grep -Fq "file format: $format"

connected=1
cleanup() {
  if [ "$connected" -eq 1 ]; then
    sudo qemu-nbd --disconnect "$device" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

sudo qemu-nbd --connect="$device" --format="$format" "$image"
sudo udevadm settle

verify_fs() {
  node=$1
  expected=$2
  if ! sudo blkid -s TYPE -o value "$node" | grep -Fxq "$expected"; then
    echo "Expected $expected filesystem on $node" >&2
    exit 1
  fi
}

verify_gpt() {
  table=$(sudo sfdisk --dump "$device")
  printf '%s\n' "$table" | grep -Fq 'label: gpt'
}

case "$layout" in
  none)
    verify_fs "$device" ext4
    ;;
  bios)
    verify_gpt
    table=$(sudo sfdisk --dump "$device")
    printf '%s\n' "$table" | grep -Fq 'LegacyBIOSBootable'
    verify_fs "${device}p1" ext4
    ;;
  uefi)
    verify_gpt
    verify_fs "${device}p1" vfat
    verify_fs "${device}p2" ext4
    ;;
  *)
    echo "Unknown image layout: $layout" >&2
    exit 2
    ;;
esac
