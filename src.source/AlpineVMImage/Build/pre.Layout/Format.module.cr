private def format(config, log)
  if boot_device = @boot_device
    args = ["-F32", "-n", "EFI", boot_device]
    System::Command.run!("mkfs.fat", args, log)
  end
  args = config.image.rootfs == "ext4" ?
    ["-O", "^64bit", "-E", "nodiscard"] : ["-K"]
  args += ["-L", "root", @root_device]
  System::Command.run!("mkfs.#{config.image.rootfs}", args, log)
end
