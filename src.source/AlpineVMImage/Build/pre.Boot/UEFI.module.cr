private def uefi
  path = File.join(@root, "boot/startup.nsh")
  kernel = "vmlinuz-#{@config.alpine.kernel}"
  initrd = "initramfs-#{@config.alpine.kernel}"
  text = "#{kernel} initrd=#{initrd} root=UUID=#{@uuid} "
  text += "rootfstype=#{@config.image.rootfs} "
  text += "modules=#{@config.alpine.initfs_features.join(",")} "
  text += "console=tty0 console=ttyS0,115200\n"
  File.write(path, text)
end
