private def uefi
  path = File.join(@root, "boot/startup.nsh")
  kernel = "vmlinuz-#{@config.alpine.kernel}"
  initrd = "initramfs-#{@config.alpine.kernel}"
  text = "#{kernel} initrd=#{initrd} root=UUID=#{@uuid} "
  text += "rootfstype=#{@config.image.rootfs} "
  text += "modules=#{@config.alpine.initfs_features.join(",")} "
  text += "console=tty0 console=ttyS0,115200\n"
  File.write(path, text)
  shell = File.join(@root, "usr/share/edk2-shell/Shell.efi")
  name = @config.alpine.arch == "aarch64" ? "BOOTAA64.EFI" : "BOOTX64.EFI"
  loader = File.join(@root, "boot/EFI/BOOT", name)
  FileUtils.mkdir_p(File.dirname(loader))
  FileUtils.cp(shell, loader)
end
