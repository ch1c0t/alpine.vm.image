require "./spec_helper"
describe AlpineVMImage::Build::Boot do
  it "configures the BIOS serial console" do
    root = "/tmp/alpine-vm-image-bios-#{Process.pid}"
    initfs = File.join(root, "etc/mkinitfs")
    bin = File.join(root, "bin")
    FileUtils.mkdir_p(initfs); FileUtils.mkdir_p(bin)
    File.write(File.join(initfs, "mkinitfs.conf"), "features=\"\"\n")
    config_path = File.join(root, "etc/update-extlinux.conf")
    text = "root=\ndefault=\n"
    text += "default_kernel_opts=\"quiet rootfstype=ext4\"\n"
    text += "serial_port=\nserial_baud=\n"
    File.write(config_path, text)
    chroot = File.join(bin, "chroot")
    File.write(chroot, "#!/bin/sh\nexit 0\n")
    File.chmod(chroot, 0o755)
    old_path = ENV["PATH"]; ENV["PATH"] = "#{bin}:#{old_path}"
    begin
      yaml = "image:\n  boot_mode: BIOS\n"
      config = AlpineVMImage::Config.from_yaml(yaml)
      AlpineVMImage::Build::Boot.new(
        config, root, "uuid", "/dev/nbd0", IO::Memory.new
      ).run
      data = File.read(config_path)
      data.should contain("root=UUID=uuid")
      data.should contain("default=virt")
      data.should contain("console=ttyS0,115200")
      data.should contain("serial_port=0")
      data.should contain("serial_baud=115200")
      data.should_not contain("quiet")
    ensure
      ENV["PATH"] = old_path
      FileUtils.rm_rf(root)
    end
  end
end
