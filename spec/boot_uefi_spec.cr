require "./spec_helper"

describe AlpineVMImage::Build::Boot do
  it "installs the UEFI fallback shell and startup script" do
    root = "/tmp/alpine-vm-image-uefi-#{Process.pid}"
    initfs = File.join(root, "etc/mkinitfs")
    boot = File.join(root, "boot")
    shell = File.join(root, "usr/share/edk2-shell")
    [initfs, boot, shell].each { |path| FileUtils.mkdir_p(path) }
    File.write(File.join(initfs, "mkinitfs.conf"), "features=\"\"\n")
    File.write(File.join(shell, "Shell.efi"), "efi-shell")
    yaml = "image:\n  boot_mode: UEFI\n"
    config = AlpineVMImage::Config.from_yaml(yaml)
    begin
      AlpineVMImage::Build::Boot.new(
        config, root, "uuid", "/dev/nbd0", IO::Memory.new
      ).run
      startup = File.read(File.join(boot, "startup.nsh"))
      startup.should contain("console=tty0 console=ttyS0,115200")
      loader = File.join(boot, "EFI/BOOT/BOOTX64.EFI")
      File.read(loader).should eq("efi-shell")
    ensure
      FileUtils.rm_rf(root)
    end
  end
end
