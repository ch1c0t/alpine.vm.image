private def fstab
  text = "UUID=#{@uuid} / #{@config.image.rootfs} relatime 0 1\n"
  if @config.image.boot_mode == "UEFI"
    text += "LABEL=EFI /boot vfat rw,relatime 0 2\n"
  end
  File.write(File.join(@root, "etc/fstab"), text)
end
