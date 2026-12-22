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
mounted=0
boot_mounted=0
mountpoint=
boot_mountpoint=
cleanup() {
  if [ "$boot_mounted" -eq 1 ]; then
    sudo umount "$boot_mountpoint" >/dev/null 2>&1 || true
  fi
  if [ "$mounted" -eq 1 ]; then
    sudo umount "$mountpoint" >/dev/null 2>&1 || true
  fi
  if [ -n "$boot_mountpoint" ]; then
    rmdir "$boot_mountpoint" >/dev/null 2>&1 || true
  fi
  if [ -n "$mountpoint" ]; then
    rmdir "$mountpoint" >/dev/null 2>&1 || true
  fi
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

boot_device=
case "$layout" in
  none)
    verify_fs "$device" ext4
    root_device=$device
    ;;
  bios)
    verify_gpt
    table=$(sudo sfdisk --dump "$device")
    printf '%s\n' "$table" | grep -Fq 'LegacyBIOSBootable'
    root_device="$device"p1
    verify_fs "$root_device" ext4
    ;;
  uefi)
    verify_gpt
    boot_device="$device"p1
    root_device="$device"p2
    verify_fs "$boot_device" vfat
    verify_fs "$root_device" ext4
    ;;
  *)
    echo "Unknown image layout: $layout" >&2
    exit 2
    ;;
esac

mountpoint=$(mktemp -d)
sudo mount -o ro "$root_device" "$mountpoint"
mounted=1

database="$mountpoint/lib/apk/db/installed"
for package in qemu-guest-agent qemu-guest-agent-openrc font-terminus; do
  sudo grep -Fxq "P:$package" "$database"
done

sudo test -f "$mountpoint/etc/init.d/qemu-guest-agent"
sudo test -L "$mountpoint/etc/runlevels/default/qemu-guest-agent"
sudo test -f "$mountpoint/usr/share/consolefonts/ter-124n.psf.gz"
sudo grep -Fxq 'consolefont="ter-124n"' \
  "$mountpoint/etc/conf.d/consolefont"
sudo test -f "$mountpoint/etc/init.d/consolefont"
sudo test -L "$mountpoint/etc/runlevels/boot/consolefont"

sudo test -f "$mountpoint/etc/conf.d/qemu-guest-agent"
sudo grep -Fq '/sys/class/virtio-ports/*/name' \
  "$mountpoint/etc/conf.d/qemu-guest-agent"
sudo grep -Fxq "virtio_console" "$mountpoint/etc/modules"

if [ -n "$boot_device" ]; then
  sudo grep -Fxq "P:edk2-shell" "$database"
  boot_mountpoint=$(mktemp -d)
  sudo mount -o ro "$boot_device" "$boot_mountpoint"
  boot_mounted=1
  sudo test -f "$boot_mountpoint/startup.nsh"
  sudo test -f "$boot_mountpoint/EFI/BOOT/BOOTX64.EFI"
fi
