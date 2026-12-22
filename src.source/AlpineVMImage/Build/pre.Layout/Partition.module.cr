private def partition(device, config, log)
  return unless config.image.boot_mode == "UEFI"
  table = "label: gpt\n"
  table += "name=efi,type=U,size=128M,bootable\n"
  table += "name=system,type=L\n"
  System::Command.run!("sfdisk", [device], log, table)
  @boot_device = "#{device}p1"
  @root_device = "#{device}p2"
  sleep 1.seconds
  unless File.exists?(@boot_device) && File.exists?(@root_device)
    raise System::Error.new("Partition nodes are missing")
  end
end
