require "./spec_helper"

describe AlpineVMImage::Build::Boot do
  it "configures the UEFI serial console" do
    root = "/tmp/alpine-vm-image-uefi-#{Process.pid}"
    initfs = File.join(root, "etc/mkinitfs")
    boot = File.join(root, "boot")
    FileUtils.mkdir_p(initfs)
    FileUtils.mkdir_p(boot)
    File.write(File.join(initfs, "mkinitfs.conf"), "features=\"\"\n")
    yaml = "image:\n  boot_mode: UEFI\n"
    config = AlpineVMImage::Config.from_yaml(yaml)
    AlpineVMImage::Build::Boot.new(
      config, root, "uuid", "/dev/nbd0", IO::Memory.new
    ).run
    startup = File.read(File.join(boot, "startup.nsh"))
    startup.should contain("console=tty0 console=ttyS0,115200")
    FileUtils.rm_rf(root)
  end
end
