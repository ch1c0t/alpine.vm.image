private def partition(device, config, log)
  mode = config.image.boot_mode
  return unless config.image.partition || mode == "UEFI"
  table = "label: gpt\n"
  if mode == "BIOS"
    table += "name=system,type=L,bootable,"
    table += "attrs=LegacyBIOSBootable\n"
  else
    table += "name=efi,type=U,size=128M,bootable\n"
    table += "name=system,type=L\n"
  end
  Host::Command.run!("sfdisk", [device], log, table)
  if mode == "UEFI"
    @boot_device = "#{device}p1"
    @root_device = "#{device}p2"
  else
    @root_device = "#{device}p1"
  end
  sleep 1.seconds
  raise Exception.new("Missing root partition") unless
    File.exists?(@root_device)
  if boot = @boot_device
    raise Exception.new("Missing EFI partition") unless File.exists?(boot)
  end
end
