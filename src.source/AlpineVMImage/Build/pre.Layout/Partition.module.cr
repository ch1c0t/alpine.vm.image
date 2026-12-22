private def partition(device, config, log)
  return unless config.image.boot_mode == "UEFI"
  table = "label: gpt\n"
  table += "name=efi,type=U,size=128M,bootable\n"
  table += "name=system,type=L\n"
  Host::Command.run!("sfdisk", [device], log, table)
  boot = "#{device}p1"
  root = "#{device}p2"
  @boot_device = boot
  @root_device = root
  sleep 1.seconds
  unless File.exists?(boot) && File.exists?(root)
    raise Exception.new("Partition nodes are missing")
  end
end
